package ch.paynesh.portal.registration;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.util.UriComponentsBuilder;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.PageErrors;
import jakarta.servlet.http.HttpServletResponse;

/**
 * The link of the confirmation e-mail: first the choice of the PIN, afterwards the progress (spec self-registration,
 * "E-mail confirmation", "Admin PIN chosen by the registrant" and "Automatic provisioning"). Only the POST confirms,
 * because mail scanners open links too.
 */
@Controller
class ConfirmController {

	private final RegistrationService service;

	private final PortalProperties properties;

	ConfirmController(RegistrationService service, PortalProperties properties) {
		this.service = service;
		this.properties = properties;
	}

	@GetMapping("/confirm")
	String show(@RequestParam(name = "t", defaultValue = "") String token, Model model, HttpServletResponse response) {
		Registration registration = service.byToken(token).orElseThrow(PageErrors.NotFound::new);
		return page(registration, token, Map.of(), model, response);
	}

	@PostMapping("/confirm")
	String confirm(@RequestParam(name = "t", defaultValue = "") String token,
			@RequestParam(defaultValue = "") String pin, @RequestParam(defaultValue = "") String pinRepeat,
			Model model, HttpServletResponse response) {
		Registration registration = service.byToken(token).orElseThrow(PageErrors.NotFound::new);
		if (registration.status().equals("submitted")) {
			String error = !PinHasher.validFormat(pin) ? "error.pin.format"
					: !pin.equals(pinRepeat) ? "error.pin.differ" : null;
			if (error != null) {
				response.setStatus(HttpStatus.BAD_REQUEST.value());
				return page(registration, token, Map.of("pin", error), model, response);
			}
			service.confirm(registration, pin);
		}
		Object lang = model.getAttribute("language");
		return "redirect:" + UriComponentsBuilder.fromPath("/confirm")
			.queryParam("t", token)
			.queryParam("lang", ((Language) lang).code())
			.toUriString();
	}

	private String page(Registration registration, String token, Map<String, String> errors, Model model,
			HttpServletResponse response) {
		model.addAttribute("registration", registration);
		model.addAttribute("token", token);
		model.addAttribute("errors", errors);
		switch (registration.status()) {
			case "submitted" -> {
				return "confirm";
			}
			case "expired" -> {
				response.setStatus(HttpStatus.GONE.value());
				return "expired";
			}
			default -> {
				model.addAttribute("progress", switch (registration.status()) {
					case "waiting" -> "waiting";
					case "failed" -> "delayed";
					case "ready" -> "ready";
					default -> "setup";
				});
				model.addAttribute("refresh", "setup".equals(model.getAttribute("progress")));
				model.addAttribute("businessUrl", properties.businessUrl(registration.code()));
				return "progress";
			}
		}
	}

}
