package ch.paynesh.pos.printing;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

import javax.imageio.ImageIO;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.business.PerBusiness;
import ch.paynesh.pos.business.PerBusinessState;

import ch.paynesh.pos.settings.LogoStore;

/**
 * The logo as a mono raster for a paper width (change add-business-logo, design D6; add-escpos-printers, design D2):
 * at most 384 dots wide on 80 mm paper and 256 on 58 mm. Shared by every transport.
 */
@Component
public class LogoRasters {

	private static final Logger log = LoggerFactory.getLogger(LogoRasters.class);

	private final LogoStore logos;

	/**
	 * Rasters by logo reference and paper width, per business (change share-hosted-backend, design D6); files are
	 * content-addressed and never change, so entries stay valid.
	 */
	private final PerBusiness<Map<String, MonoRaster>> perBusiness;

	public LogoRasters(LogoStore logos) {
		this.logos = logos;
		this.perBusiness = PerBusiness.single(ConcurrentHashMap::new);
	}

	@Autowired
	public LogoRasters(LogoStore logos, PerBusinessState state) {
		this.logos = logos;
		this.perBusiness = state.create(ConcurrentHashMap::new);
	}

	/**
	 * Computed when the job is sent. Empty, with a warning, if the file is missing or unreadable; the ticket then
	 * prints without it (add-business-logo, design D4).
	 */
	public Optional<MonoRaster> raster(String ref, Printer.PaperWidth paper) {
		String key = ref + "@" + paper.mm();
		Map<String, MonoRaster> rasters = perBusiness.get();
		MonoRaster cached = rasters.get(key);
		if (cached != null) {
			return Optional.of(cached);
		}
		byte[] png = logos.read(ref).orElse(null);
		if (png == null) {
			log.warn("Logo {} is missing; printing the ticket without it", ref);
			return Optional.empty();
		}
		try {
			var image = ImageIO.read(new ByteArrayInputStream(png));
			if (image == null) {
				throw new IOException("not an image");
			}
			MonoRaster raster = MonoRaster.of(image, paper.maxImageDots(), MonoRaster.MAX_HEIGHT);
			if (rasters.size() >= 8) {
				rasters.clear();
			}
			rasters.put(key, raster);
			return Optional.of(raster);
		}
		catch (IOException | RuntimeException ex) {
			log.warn("Logo {} cannot be read; printing the ticket without it", ref, ex);
			return Optional.empty();
		}
	}

}
