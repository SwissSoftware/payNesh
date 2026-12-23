package ch.paynesh.pos.business;

/**
 * Code that needs a business found none on a shared backend (change share-hosted-backend, design D2). Thrown instead
 * of falling back to a default, so a bug can never reach another business's data.
 */
public class NoBusinessException extends IllegalStateException {

	private static final long serialVersionUID = 1L;

	public NoBusinessException() {
		super("No business is bound to this request or job");
	}

}
