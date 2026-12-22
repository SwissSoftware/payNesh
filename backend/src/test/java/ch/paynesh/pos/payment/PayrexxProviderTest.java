package ch.paynesh.pos.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import com.sun.net.httpserver.HttpServer;

import ch.paynesh.pos.payment.PaymentProvider.Credentials;
import ch.paynesh.pos.payment.PaymentProvider.PaymentMethod;
import ch.paynesh.pos.payment.PaymentProvider.PaymentRequest;
import ch.paynesh.pos.payment.PaymentProvider.PaymentStatus;
import ch.paynesh.pos.payment.PaymentProvider.RedirectUrls;
import tools.jackson.databind.json.JsonMapper;

/**
 * Payrexx against a stubbed HTTP server: signature, request body, and status mapping (change self-ordering, design D3;
 * spec online-payment, "Payment session", "Payment methods", "Immediate capture").
 */
class PayrexxProviderTest {

	private static final Credentials CREDENTIALS = new Credentials("baeren", "s3cret");

	private HttpServer server;

	private final List<Recorded> requests = new CopyOnWriteArrayList<>();

	private volatile int status = 200;

	private volatile String answer = "{}";

	private PayrexxProvider provider;

	record Recorded(String method, String path, String query, String body) {
	}

	@BeforeEach
	void start() throws IOException {
		server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
		server.createContext("/", exchange -> {
			String body = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
			requests.add(new Recorded(exchange.getRequestMethod(), exchange.getRequestURI().getPath(),
					exchange.getRequestURI().getRawQuery(), body));
			byte[] out = answer.getBytes(StandardCharsets.UTF_8);
			exchange.getResponseHeaders().add("Content-Type", "application/json");
			exchange.sendResponseHeaders(status, out.length);
			exchange.getResponseBody().write(out);
			exchange.close();
		});
		server.start();
		provider = new PayrexxProvider("http://127.0.0.1:" + server.getAddress().getPort() + "/v1.0",
				JsonMapper.builder().build());
	}

	@AfterEach
	void stop() {
		server.stop(0);
	}

	@Test
	void createSendsAmountCurrencyMethodsRedirectsAndReferenceSigned() {
		answer = """
				{"status":"success","data":[{"id":4711,"hash":"abc","link":"https://baeren.payrexx.com/?payment=abc","status":"waiting"}]}""";

		var session = provider.create(CREDENTIALS, request("CHF", 1250));

		assertThat(session.providerRef()).isEqualTo("4711");
		assertThat(session.paymentUrl()).isEqualTo("https://baeren.payrexx.com/?payment=abc");
		Recorded r = requests.getFirst();
		assertThat(r.method()).isEqualTo("POST");
		assertThat(r.path()).isEqualTo("/v1.0/Gateway/");
		assertThat(r.query()).isEqualTo("instance=baeren");
		Map<String, String> form = form(r.body());
		assertThat(form).containsEntry("amount", "1250")
			.containsEntry("currency", "CHF")
			.containsEntry("referenceId", "42")
			.containsEntry("validity", "15")
			.containsEntry("preAuthorization", "0")
			.containsEntry("reservation", "0")
			.containsEntry("successRedirectUrl", "https://sonne.paynesh.ch/order/?t=tok&r=success")
			.containsEntry("failedRedirectUrl", "https://sonne.paynesh.ch/order/?t=tok&r=failed")
			.containsEntry("cancelRedirectUrl", "https://sonne.paynesh.ch/order/?t=tok&r=cancel");
		assertThat(form.entrySet().stream().filter(e -> e.getKey().startsWith("pm[")).map(Map.Entry::getValue))
			.containsExactly("twint", "visa", "mastercard");
		// The signature covers exactly the parameters before it.
		String unsigned = r.body().substring(0, r.body().lastIndexOf("&ApiSignature="));
		assertThat(form.get("ApiSignature")).isEqualTo(PayrexxProvider.hmac(unsigned, "s3cret"));
	}

	/** Scenario "Euro business": only card payment. */
	@Test
	void euroPaymentsOfferNoTwint() {
		answer = """
				{"status":"success","data":[{"id":1,"link":"https://x.payrexx.com/?payment=h"}]}""";

		provider.create(CREDENTIALS, request("EUR", 900));

		Map<String, String> form = form(requests.getFirst().body());
		assertThat(form).containsEntry("currency", "EUR");
		assertThat(form.entrySet().stream().filter(e -> e.getKey().startsWith("pm[")).map(Map.Entry::getValue))
			.containsExactly("visa", "mastercard");
	}

	@Test
	void fetchMapsAConfirmedGatewayToACapturedPaymentOfTheConfirmedTransactions() {
		answer = """
				{"status":"success","data":[{"id":4711,"status":"confirmed","amount":1250,"currency":"CHF",
				 "invoices":[{"transactions":[{"id":9,"status":"confirmed","amount":1000}]}]}]}""";

		var payment = provider.fetch(CREDENTIALS, "4711");

		assertThat(payment.status()).isEqualTo(PaymentStatus.CAPTURED);
		assertThat(payment.amountRappen()).isEqualTo(1000);
		assertThat(payment.currency()).isEqualTo("CHF");
		Recorded r = requests.getFirst();
		assertThat(r.method()).isEqualTo("GET");
		assertThat(r.path()).isEqualTo("/v1.0/Gateway/4711/");
		assertThat(form(r.query())).containsEntry("instance", "baeren")
			.containsEntry("ApiSignature", PayrexxProvider.hmac("", "s3cret"));
	}

	@Test
	void fetchMapsOtherGatewayStates() {
		for (var e : Map.of("waiting", PaymentStatus.OPEN, "authorized", PaymentStatus.OPEN, "cancelled",
				PaymentStatus.CANCELLED, "declined", PaymentStatus.FAILED, "expired", PaymentStatus.EXPIRED)
			.entrySet()) {
			answer = """
					{"status":"success","data":[{"id":5,"status":"%s","amount":1250,"currency":"CHF"}]}"""
				.formatted(e.getKey());
			var payment = provider.fetch(CREDENTIALS, "5");
			assertThat(payment.status()).as(e.getKey()).isEqualTo(e.getValue());
			assertThat(payment.amountRappen()).isEqualTo(1250);
		}
	}

	@Test
	void fetchRejectsReferencesThatAreNotGatewayIds() {
		assertThatThrownBy(() -> provider.fetch(CREDENTIALS, "../SignatureCheck"))
			.isInstanceOf(PaymentProviderException.class);
		assertThat(requests).isEmpty();
	}

	/** Spec online-payment, "Test credentials". */
	@Test
	void wrongCredentialsAreReportedAsRejected() {
		status = 401;
		answer = """
				{"status":"error","message":"The API secret is not correct"}""";

		assertThatThrownBy(() -> provider.verifyCredentials(CREDENTIALS)).isInstanceOf(PaymentProviderException.class)
			.satisfies(ex -> assertThat(((PaymentProviderException) ex).credentialsRejected()).isTrue());
		assertThat(requests.getFirst().path()).isEqualTo("/v1.0/SignatureCheck/");
	}

	@Test
	void correctCredentialsPass() {
		answer = """
				{"status":"success","data":[]}""";

		provider.verifyCredentials(CREDENTIALS);
	}

	@Test
	void unreachableProviderIsNotACredentialProblem() {
		server.stop(0);

		assertThatThrownBy(() -> provider.verifyCredentials(CREDENTIALS)).isInstanceOf(PaymentProviderException.class)
			.satisfies(ex -> assertThat(((PaymentProviderException) ex).credentialsRejected()).isFalse());
	}

	@Test
	void queryIsEncodedLikePhp() {
		assertThat(PayrexxProvider.buildQuery(List.of(Map.entry("purpose", "Café Sonne 12"),
				Map.entry("pm[0]", "twint")))).isEqualTo("purpose=Caf%C3%A9+Sonne+12&pm%5B0%5D=twint");
	}

	private static PaymentRequest request(String currency, long amount) {
		String base = "https://sonne.paynesh.ch/order/?t=tok&r=";
		return new PaymentRequest("42", amount, currency, PaymentMethod.forCurrency(currency), Duration.ofMinutes(15),
				new RedirectUrls(base + "success", base + "failed", base + "cancel"), "Order 42");
	}

	private static Map<String, String> form(String body) {
		Map<String, String> map = new LinkedHashMap<>();
		for (String pair : body.split("&")) {
			int eq = pair.indexOf('=');
			map.put(URLDecoder.decode(pair.substring(0, eq), StandardCharsets.UTF_8),
					URLDecoder.decode(pair.substring(eq + 1), StandardCharsets.UTF_8));
		}
		return map;
	}

}
