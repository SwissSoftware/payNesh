package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.file.Path;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.menu.ImageStore;
import ch.paynesh.pos.support.SharedTenancyTest;
import ch.paynesh.pos.support.TestImages;

/** One image directory per business in a shared backend (design D8, task 2.8). */
class SharedImagesTest extends SharedTenancyTest {

	@Autowired
	ImageStore images;

	@Test
	void sameImageInTwoBusinessesIsStoredInTwoDirectories() throws Exception {
		byte[] upload = TestImages.png(64, 64);

		String atBaeren = in(BAEREN, () -> images.store(upload));
		mvc.perform(as(SONNE, get("/images/" + atBaeren))).andExpect(status().isNotFound());
		String atSonne = in(SONNE, () -> images.store(upload));

		assertThat(atSonne).isEqualTo(atBaeren);
		Path baerenFile = in(BAEREN, () -> images.find(atBaeren)).orElseThrow();
		Path sonneFile = in(SONNE, () -> images.find(atSonne)).orElseThrow();
		assertThat(baerenFile).isNotEqualTo(sonneFile);
		assertThat(baerenFile.getParent()).isEqualTo(Path.of("target/shared-tenancy/images/baeren").toAbsolutePath());
		assertThat(sonneFile.getParent()).isEqualTo(Path.of("target/shared-tenancy/images/sonne").toAbsolutePath());
		mvc.perform(as(SONNE, get("/images/" + atSonne))).andExpect(status().isOk());
	}

}
