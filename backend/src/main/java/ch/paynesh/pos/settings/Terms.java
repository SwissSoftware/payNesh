package ch.paynesh.pos.settings;

/**
 * The names the apps use for the {@code waiter} role, for menu items, and for sending an order (spec
 * business-features, "Configurable terms"). Stored roles and states never change with them.
 */
public record Terms(String waiter, String items, String send) {

	public static final int MAX_LENGTH = 30;

	/** The Event/Restaurant defaults in {@code language} (change add-multilanguage-support, design D5). */
	public static Terms defaults(Language language) {
		return Template.EVENT.terms(language);
	}

	/**
	 * The terms after a language change: each term still equal to {@code oldDefaults} gets the matching term of
	 * {@code newDefaults}; renamed terms stay (design D5).
	 */
	public Terms relabel(Terms oldDefaults, Terms newDefaults) {
		return new Terms(waiter.equals(oldDefaults.waiter) ? newDefaults.waiter : waiter,
				items.equals(oldDefaults.items) ? newDefaults.items : items,
				send.equals(oldDefaults.send) ? newDefaults.send : send);
	}

}
