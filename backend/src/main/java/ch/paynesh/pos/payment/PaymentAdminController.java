package ch.paynesh.pos.payment;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.payment.PaymentSettingsRepository.PaymentSettings;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;

/** Payment provider settings, admins only (spec online-payment, "Payment provider settings"). */
@RestController
@RequestMapping("/admin/payment-provider")
@Tag(name = "Payment provider")
public class PaymentAdminController {

	private final PaymentSettingsService service;

	public PaymentAdminController(PaymentSettingsService service) {
		this.service = service;
	}

	/** The secret itself is never returned, only {@code secretSaved}. */
	public record PaymentProviderView(String provider, String instance, boolean secretSaved,
			@Schema(description = "Providers that can be chosen") List<String> providers) {
	}

	public record SavePaymentProviderRequest(@Schema(allowableValues = "payrexx") String provider, String instance,
			@Schema(description = "API secret; blank or missing keeps the saved one") String secret) {
	}

	public record TestResult(boolean ok) {
	}

	private PaymentProviderView view(PaymentSettings s) {
		return new PaymentProviderView(s.provider(), s.instance(), s.secret() != null, service.providerKeys());
	}

	@GetMapping
	@Operation(summary = "Payment provider settings", description = "The API secret is never returned.")
	public PaymentProviderView get() {
		return view(service.get());
	}

	@PutMapping
	@Operation(summary = "Save the payment provider credentials",
			description = "provider must be payrexx. instance is the Payrexx instance name (lower-case letters, digits, "
					+ "hyphens). A blank secret keeps the saved one; the first save needs it.")
	public PaymentProviderView save(@RequestBody SavePaymentProviderRequest r) {
		return view(service.save(r.provider(), r.instance(), r.secret()));
	}

	@PostMapping("/test")
	@Operation(summary = "Test the saved credentials with the provider",
			description = "409 if no credentials are saved or the provider rejects them, 502 if the provider cannot "
					+ "be reached.")
	public TestResult test() {
		service.test();
		return new TestResult(true);
	}

}
