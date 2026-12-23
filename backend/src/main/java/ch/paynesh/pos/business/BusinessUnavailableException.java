package ch.paynesh.pos.business;

import java.sql.SQLException;
import java.sql.SQLTransientConnectionException;

/**
 * The database of a business cannot be used: it does not run, is being restored, or does not accept connections
 * (change share-hosted-backend, design D4). Requests that hit it get the "not available" answer
 * ({@link BusinessProblems}).
 */
public class BusinessUnavailableException extends SQLTransientConnectionException {

	private static final long serialVersionUID = 1L;

	public BusinessUnavailableException(String code, Throwable cause) {
		super("Business " + code + " is not available", cause);
	}

	/** Whether {@code ex} or one of its causes is this exception. */
	public static boolean causedBy(Throwable ex) {
		return find(ex, t -> t instanceof BusinessUnavailableException);
	}

	/**
	 * Whether {@code ex} comes from a business database that is gone: this exception, or a connection that the database
	 * ended or lost while it was in use (SQL state class 08, or 57P01-57P03 "terminated by the administrator", "crash
	 * shutdown", "cannot connect now"). Hikari drops such a connection, and the next request finds out whether the
	 * database is still unreachable.
	 */
	public static boolean databaseGone(Throwable ex) {
		return find(ex, t -> t instanceof BusinessUnavailableException
				|| t instanceof SQLException sql && sql.getSQLState() != null
						&& (sql.getSQLState().startsWith("08") || sql.getSQLState().matches("57P0[1-3]")));
	}

	private static boolean find(Throwable ex, java.util.function.Predicate<Throwable> test) {
		for (Throwable t = ex; t != null; t = t.getCause()) {
			if (test.test(t)) {
				return true;
			}
			if (t.getCause() == t) {
				break;
			}
		}
		return false;
	}

}
