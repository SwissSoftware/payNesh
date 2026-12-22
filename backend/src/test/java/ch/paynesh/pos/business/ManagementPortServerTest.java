package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;

import ch.paynesh.pos.support.MultiBusinessTest;

/**
 * The management port is a second connector of the real server (change share-hosted-backend, design D3; task 1.2):
 * {@code /internal/businesses} answers there and not on the API port that Caddy forwards to.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
		properties = { "pos.printing.worker-enabled=false", "pos.guest.jobs-enabled=false",
				"pos.tenants.reload-interval=1h", "pos.tenants.management-port=" + ManagementPortServerTest.PORT,
				"pos.tenants-dir=target/test-tenants", "pos.image-dir=target/test-images-multi" })
class ManagementPortServerTest extends MultiBusinessTest {

	static final int PORT = 18092;

	@LocalServerPort
	int apiPort;

	private static HttpResponse<String> get(int port, String path, String business) throws Exception {
		var request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path));
		if (business != null) {
			request.header("X-Pos-Business", business);
		}
		return HttpClient.newHttpClient().send(request.build(), HttpResponse.BodyHandlers.ofString());
	}

	@Test
	void internalEndpointsAnswerOnlyOnTheManagementPort() throws Exception {
		assertThat(get(PORT, "/internal/businesses", null).statusCode()).isEqualTo(200);
		assertThat(get(PORT, "/internal/businesses", null).body()).contains("\"code\":\"baeren\"");
		assertThat(get(apiPort, "/internal/businesses", null).statusCode()).isEqualTo(404);
		assertThat(get(apiPort, "/internal/businesses", BAEREN).statusCode()).isEqualTo(404);
		assertThat(get(apiPort, "/installation", BAEREN).statusCode()).isEqualTo(200);
		assertThat(get(PORT, "/installation", BAEREN).statusCode()).isEqualTo(404);
	}

}
