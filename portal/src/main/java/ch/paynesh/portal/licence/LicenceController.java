package ch.paynesh.portal.licence;

import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import ch.paynesh.portal.common.AddressLimit;
import ch.paynesh.portal.common.Inputs;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.PageErrors;
import ch.paynesh.portal.licence.LicenceService.Form;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/** The licence page: with a personal link the request, without one the form that sends the link again. */
@Controller
class LicenceController {

	private final LicenceService service;

	private final AddressLimit limit;

	LicenceController(LicenceService service, AddressLimit limit) {
		this.service = service;
		this.limit = limit;
	}

	@GetMapping("/licence")
	String show(@RequestParam(name = "b", defaultValue = "") String code,
			@RequestParam(name = "t", defaultValue = "") String token, Model model) {
		if (token.isEmpty()) {
			return resendForm(model, code, "", Map.of());
		}
		Business business = service.byLink(code, token).orElseThrow(PageErrors.NotFound::new);
		var open = service.openRequest(code);
		model.addAttribute("open", open.isPresent());
		return requestForm(model, business, token, open.orElse(defaults(business)), Map.of());
	}

	@PostMapping("/licence")
	String request(@RequestParam(name = "b", defaultValue = "") String code,
			@RequestParam(name = "t", defaultValue = "") String token, @RequestParam(required = false) String billingName,
			@RequestParam(required = false) String billingAddress, @RequestParam(required = false) String contact,
			@RequestParam(required = false) String message, Model model, Locale locale, HttpServletResponse response) {
		Business business = service.byLink(code, token).orElseThrow(PageErrors.NotFound::new);
		Map<String, Inputs.Error> errors = new LinkedHashMap<>();
		Form form = LicenceService.check(new Form(billingName, billingAddress, contact, message), errors);
		if (!errors.isEmpty()) {
			response.setStatus(HttpStatus.BAD_REQUEST.value());
			return requestForm(model, business, token, form, errors);
		}
		service.request(business, form, Language.of(locale));
		return PageErrors.message(model, "licence.sent");
	}

	@PostMapping("/licence/link")
	String sendLink(@RequestParam(defaultValue = "") String code, @RequestParam(defaultValue = "") String email,
			@RequestParam(required = false) String website, Model model, HttpServletRequest request,
			HttpServletResponse response) {
		if (website != null && !website.isEmpty()) {
			return PageErrors.message(model, "resend.sent");
		}
		Map<String, Inputs.Error> errors = new LinkedHashMap<>();
		String cleanCode = Inputs.text(code, "code", 30, true, errors).toLowerCase(Locale.ROOT);
		String cleanEmail = Inputs.email(email, "email", errors);
		if (!errors.isEmpty()) {
			response.setStatus(HttpStatus.BAD_REQUEST.value());
			return resendForm(model, cleanCode, cleanEmail, errors);
		}
		if (!limit.tryAcquire("licence-link", request.getRemoteAddr())) {
			response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
			model.addAttribute("problem", "error.tooMany");
			return resendForm(model, cleanCode, cleanEmail, errors);
		}
		service.sendLink(cleanCode, cleanEmail);
		return PageErrors.message(model, "resend.sent");
	}

	private static Form defaults(Business b) {
		return b.hasContact() ? new Form(b.businessName(), "", b.contactName() + ", " + b.email()
				+ (b.phone() == null ? "" : ", " + b.phone()), "") : new Form("", "", "", "");
	}

	private static String requestForm(Model model, Business business, String token, Form form,
			Map<String, Inputs.Error> errors) {
		model.addAttribute("business", business);
		model.addAttribute("token", token);
		model.addAttribute("form", form);
		model.addAttribute("errors", errors);
		return "licence";
	}

	private static String resendForm(Model model, String code, String email, Map<String, Inputs.Error> errors) {
		model.addAttribute("code", code);
		model.addAttribute("email", email);
		model.addAttribute("errors", errors);
		return "resend";
	}

}
