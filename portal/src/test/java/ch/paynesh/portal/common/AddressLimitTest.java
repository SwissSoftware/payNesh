package ch.paynesh.portal.common;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class AddressLimitTest {

	@Test
	void anIpv6NetworkCountsAsOneAddress() {
		assertThat(AddressLimit.network("2001:db8:1:2::1")).isEqualTo(AddressLimit.network("2001:db8:1:2:ffff::9"))
			.isNotEqualTo(AddressLimit.network("2001:db8:1:3::1"));
		assertThat(AddressLimit.network("192.0.2.1")).isEqualTo("192.0.2.1");
		assertThat(AddressLimit.network(null)).isEqualTo("null");
	}

}
