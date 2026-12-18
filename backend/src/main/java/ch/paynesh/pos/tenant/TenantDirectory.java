package ch.paynesh.pos.tenant;

import java.util.List;

/** The businesses that currently serve requests, for background jobs that run for each of them (design D6). */
public interface TenantDirectory {

	List<Tenant> ready();

}
