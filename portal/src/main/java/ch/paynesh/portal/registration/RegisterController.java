package ch.paynesh.portal.registration;

import java.util.Locale;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.AddressLimit;
import ch.paynesh.portal.common.Inputs;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.PageErrors;
import ch.paynesh.portal.registration.RegistrationService.Form;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/** Public registration form (spec self-registration, "Public registration form"). */
@Controller
class RegisterController {

	private final RegistrationService service;

	private final BusinessCodes codes;

	private final AddressLimit limit;

	private final PortalProperties properties;

	RegisterController(RegistrationService service, BusinessCodes codes, AddressLimit limit,
			PortalProperties properties) {
		this.service = service;
		this.codes = codes;
		this.limit = limit;
		this.properties = properties;
	}

	/** The app offers registration only if this answers (design D2). This service runs only while it is on. */
	@GetMapping("/signup-info")
	@CrossOrigin
	@ResponseBody
	Map<String, Boolean> info() {
		return Map.of("enabled", true);
	}

	@GetMapping("/register")
	String form(Model model, Locale locale) {
		return form(model, new Form("", "", "", "", "", Language.of(locale).code(), false), Map.of());
	}

	/** Used by the page's script while the name is typed. */
	@GetMapping("/register/code")
	@ResponseBody
	Map<String, String> suggest(@RequestParam String name) {
		String clean = Inputs.clean(name);
		return Map.of("code", clean.length() > 200 ? "" : codes.suggest(clean));
	}

	@PostMapping("/register")
	String submit(@RequestParam(required = false) String businessName, @RequestParam(required = false) String code,
			@RequestParam(required = false) String contactName, @RequestParam(required = false) String email,
			@RequestParam(required = false) String phone, @RequestParam(required = false) String language,
			@RequestParam(required = false) String accept, @RequestParam(required = false) String website, Model model,
			HttpServletRequest request, HttpServletResponse response) {
		if (website != null && !website.isEmpty()) {
			// People do not see this field; the sender is told nothing.
			return sent(model);
		}
		var checked = service.check(new Form(businessName, code, contactName, email, phone, language, accept != null));
		Map<String, Inputs.Error> errors = checked.errors();
		if (errors.isEmpty() && !limit.tryAcquire("register", request.getRemoteAddr())) {
			response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
			model.addAttribute("problem", "error.tooMany");
			return form(model, checked.form(), errors);
		}
		if (errors.isEmpty() && !service.submit(checked.form())) {
			errors.put("code", new Inputs.Error("error.code.taken"));
		}
		if (!errors.isEmpty()) {
			response.setStatus(HttpStatus.BAD_REQUEST.value());
			return form(model, checked.form(), errors);
		}
		return sent(model);
	}

	private String sent(Model model) {
		return PageErrors.message(model, "sent", properties.mailFrom());
	}

	private String form(Model model, Form form, Map<String, Inputs.Error> errors) {
		model.addAttribute("form", form);
		model.addAttribute("errors", errors);
		return "register";
	}

}
