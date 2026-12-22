package ch.paynesh.pos.business;

/**
 * Work that runs for each business after its database was migrated, with the business bound (change
 * share-hosted-backend, design D5): on site the same work runs once at startup.
 */
public interface BusinessStartup {

	/** {@code initialLanguage} is the language the business registered with, or empty. */
	void businessStarted(String code, String initialLanguage);

}
