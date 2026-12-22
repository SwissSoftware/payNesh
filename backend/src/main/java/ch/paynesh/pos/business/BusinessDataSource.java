package ch.paynesh.pos.business;

import java.sql.Connection;
import java.sql.SQLException;

import org.springframework.jdbc.datasource.AbstractDataSource;

/**
 * Routing data source of a shared hosted backend (change share-hosted-backend, design D4): every connection comes from
 * the pool of the current business. Without a business it throws {@link NoBusinessException} instead of choosing one.
 * The business is fixed before a transaction starts, so Spring's JDBC transaction manager works unchanged.
 */
class BusinessDataSource extends AbstractDataSource {

	private final BusinessRegistry registry;

	private final CurrentBusiness current;

	BusinessDataSource(BusinessRegistry registry, CurrentBusiness current) {
		this.registry = registry;
		this.current = current;
	}

	@Override
	public Connection getConnection() throws SQLException {
		return registry.connection(current.code());
	}

	@Override
	public Connection getConnection(String username, String password) throws SQLException {
		throw new SQLException("Each business connects with its own role; use getConnection()");
	}

}
