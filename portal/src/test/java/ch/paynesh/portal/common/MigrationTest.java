package ch.paynesh.portal.common;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;

import ch.paynesh.portal.support.PortalTest;

/** Design D3, D5, D9. */
class MigrationTest extends PortalTest {

	@Test
	void aCodeIsReservedOnceUntilTheRegistrationExpires() {
		insert("baeren", "a@example.com");
		assertThatThrownBy(() -> insert("baeren", "b@example.com")).isInstanceOf(DuplicateKeyException.class);

		jdbc.sql("UPDATE registration SET status = 'expired'").update();
		insert("baeren", "b@example.com");
		insert("linde", "a@example.com");
	}

	@Test
	void anAddressHasOneRegistration() {
		insert("baeren", "a@example.com");
		assertThatThrownBy(() -> insert("linde", "a@example.com")).isInstanceOf(DuplicateKeyException.class);
	}

	@Test
	void thePinHashExistsOnlyWhileItIsNeeded() {
		insert("baeren", "a@example.com");
		assertThatThrownBy(() -> jdbc.sql("UPDATE registration SET status = 'confirmed'").update())
			.isInstanceOf(DataIntegrityViolationException.class);
		jdbc.sql("UPDATE registration SET status = 'confirmed', pin_hash = 'h'").update();
		assertThatThrownBy(() -> jdbc.sql("UPDATE registration SET status = 'ready'").update())
			.isInstanceOf(DataIntegrityViolationException.class);
		jdbc.sql("UPDATE registration SET status = 'ready', pin_hash = NULL").update();
	}

	@Test
	void aBusinessHasOneOpenLicenceRequest() {
		mirror("baeren", "trial", "2027-03-31", "active");
		request();
		assertThatThrownBy(this::request).isInstanceOf(DuplicateKeyException.class);
		jdbc.sql("UPDATE licence_request SET status = 'closed'").update();
		request();
		assertThat(jdbc.sql("SELECT count(*) FROM licence_request").query(Long.class).single()).isEqualTo(2);
	}

	private void request() {
		jdbc.sql("""
				INSERT INTO licence_request (code, billing_name, billing_address, contact, language, plan_before,
				    created_at, updated_at) VALUES ('baeren', 'n', 'a', 'c', 'de', 'trial', now(), now())""").update();
	}

	private void insert(String code, String email) {
		jdbc.sql("""
				INSERT INTO registration (code, business_name, contact_name, email, language, terms_version,
				    terms_accepted_at, token_hash, submitted_at)
				VALUES (?, 'n', 'c', ?, 'de', '1', now(), ?, now())""")
			.params(code, email, Tokens.sha256(Tokens.random()))
			.update();
	}

}
