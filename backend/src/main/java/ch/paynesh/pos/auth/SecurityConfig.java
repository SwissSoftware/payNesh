package ch.paynesh.pos.auth;

import java.time.Clock;
import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.hierarchicalroles.RoleHierarchy;
import org.springframework.security.access.hierarchicalroles.RoleHierarchyImpl;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.access.intercept.AuthorizationFilter;
import org.springframework.security.web.authentication.AnonymousAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import jakarta.servlet.DispatcherType;

import ch.paynesh.pos.common.IdempotencyFilter;
import ch.paynesh.pos.common.IdempotencyRepository;
import ch.paynesh.pos.common.Problems;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.printing.BridgeAuthenticationFilter;
import ch.paynesh.pos.printing.BridgeTokens;
import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Central permission matrix (spec staff-access, "Role-based permissions"). Admins inherit every waiter permission
 * through the role hierarchy. Stations stand outside it: they only reach {@code /station/**} and their own session.
 * Print bridges only reach {@code /bridge/**}, for their one printer.
 */
@Configuration
public class SecurityConfig {

	@Bean
	SecurityFilterChain securityFilterChain(HttpSecurity http, AuthService auth, IdempotencyRepository idempotencyKeys,
			BridgeTokens bridgeTokens, Clock clock, Texts texts) throws Exception {
		http.csrf(csrf -> csrf.disable()) // bearer tokens, no cookies
			.cors(Customizer.withDefaults())
			.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
			.httpBasic(b -> b.disable())
			.formLogin(f -> f.disable())
			.logout(l -> l.disable())
			.addFilterBefore(new TokenAuthenticationFilter(auth), AnonymousAuthenticationFilter.class)
			// Print bridges of USB printers (change add-escpos-printers, design D4).
			.addFilterBefore(new BridgeAuthenticationFilter(bridgeTokens), AnonymousAuthenticationFilter.class)
			// After authorization, so only permitted requests claim a key and keys are scoped per staff member.
			.addFilterAfter(new IdempotencyFilter(idempotencyKeys, clock, texts), AuthorizationFilter.class)
			.authorizeHttpRequests(routes -> routes
				// The original request was already authorized. The error dispatch only renders its response and
				// carries no authentication (the token filter does not run again), so without this rule every
				// unexpected server error would turn into a 401 and log the app out.
				.dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
				.requestMatchers(HttpMethod.GET, "/health", "/images/*", "/logos/*", "/installation").permitAll()
				.requestMatchers(HttpMethod.HEAD, "/health", "/images/*", "/logos/*").permitAll()
				.requestMatchers(HttpMethod.POST, "/auth/login").permitAll()
				.requestMatchers("/v3/api-docs/**").permitAll()
				// Staff sessions only; a print bridge is authenticated too but may reach nothing but /bridge/**.
				.requestMatchers("/auth/**").hasAnyRole("WAITER", "STATION")
				.requestMatchers(HttpMethod.GET, "/settings").hasAnyRole("WAITER", "STATION")
				.requestMatchers("/station/**").hasRole("STATION")
				.requestMatchers("/bridge/**").hasRole(BridgeAuthenticationFilter.ROLE)
				.requestMatchers("/admin/**", "/exports/**").hasRole("ADMIN")
				.anyRequest().hasRole("WAITER"))
			.exceptionHandling(e -> e
				.authenticationEntryPoint((req, res, ex) -> Problems.write(res, HttpStatus.UNAUTHORIZED, texts,
						"error.authenticationRequired"))
				.accessDeniedHandler(
						(req, res, ex) -> Problems.write(res, HttpStatus.FORBIDDEN, texts, "error.forbidden")));
		return http.build();
	}

	@Bean
	static RoleHierarchy roleHierarchy() {
		return RoleHierarchyImpl.fromHierarchy("ROLE_ADMIN > ROLE_WAITER");
	}

	/**
	 * Browser origins allowed to call the API: {@code pos.cors-allowed-origins}; in a shared backend only the
	 * subdomain of the request's business, {@code https://<code>.<pos.cloud-domain>} (change
	 * shared-backend-for-hosted-businesses, design D6).
	 */
	@Bean
	CorsConfigurationSource corsConfigurationSource(@Value("${pos.cors-allowed-origins}") List<String> origins,
			@Value("${pos.cloud-domain:}") String cloudDomain, Tenants tenants) {
		if (!tenants.isShared()) {
			var source = new UrlBasedCorsConfigurationSource();
			source.registerCorsConfiguration("/**", cors(origins));
			return source;
		}
		if (cloudDomain.isBlank()) {
			throw new IllegalStateException("pos.tenancy=shared needs pos.cloud-domain (POS_CLOUD_DOMAIN)");
		}
		return request -> {
			Tenant tenant = tenants.currentOrNull();
			return tenant == null ? null : cors(List.of("https://" + tenant.code() + "." + cloudDomain));
		};
	}

	private static CorsConfiguration cors(List<String> origins) {
		var config = new CorsConfiguration();
		config.setAllowedOrigins(origins);
		config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE"));
		config.setAllowedHeaders(List.of("*"));
		config.setExposedHeaders(List.of("ETag", "Content-Disposition", IdempotencyFilter.REPLAYED_HEADER));
		return config;
	}

}
