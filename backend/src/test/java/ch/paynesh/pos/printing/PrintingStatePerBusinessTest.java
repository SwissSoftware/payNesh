package ch.paynesh.pos.printing;

import static ch.paynesh.pos.tenant.TenantTesting.tenant;
import static org.assertj.core.api.Assertions.assertThat;

import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Clock;
import java.time.Duration;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.TimeUnit;

import javax.imageio.ImageIO;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import ch.paynesh.pos.settings.LogoStore;
import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Two businesses of a shared backend with the same printer id and logo reference keep separate in-memory state (change
 * shared-backend-for-hosted-businesses, design D6, task 1.3).
 */
class PrintingStatePerBusinessTest {

	private static final long PRINTER = 1;

	private final Tenants tenants = Tenants.shared();

	private final Tenant baeren = tenant("baeren");

	private final Tenant sonne = tenant("sonne");

	private final PrinterStatusMonitor monitor = new PrinterStatusMonitor(null, null, null, Clock.systemUTC(),
			Duration.ofSeconds(10), tenants);

	@Test
	void printerStateAndBridgeConnectionArePerBusiness() {
		Tenants.run(baeren, () -> monitor.bridgeReported(PRINTER, PrinterState.PAPER_END, "paper"));

		assertThat(Tenants.call(baeren, () -> monitor.bridgeConnected(PRINTER))).isTrue();
		assertThat(Tenants.call(sonne, () -> monitor.bridgeConnected(PRINTER))).isFalse();

		tenants.drop("baeren");
		assertThat(Tenants.call(baeren, () -> monitor.bridgeConnected(PRINTER))).isFalse();
	}

	@Test
	void testPrintOfOneBusinessIsNotHandedToTheBridgeOfAnother() throws Exception {
		var tests = new BridgeTestPrints(monitor, Duration.ofSeconds(5), tenants);
		Tenants.run(baeren, () -> monitor.bridgeReported(PRINTER, PrinterState.READY, null));
		Tenants.run(sonne, () -> monitor.bridgeReported(PRINTER, PrinterState.READY, null));
		var result = CompletableFuture
			.supplyAsync(() -> Tenants.call(baeren, () -> tests.print(PRINTER, new byte[] { 1 })));

		var atBaeren = waitForDelivery(tests, baeren);
		assertThat(Tenants.call(sonne, () -> tests.take(PRINTER))).isEmpty();
		assertThat(Tenants.call(sonne, () -> tests.complete(PRINTER, atBaeren.id(), new PrintResult.Printed())))
			.isFalse();
		assertThat(Tenants.call(baeren, () -> tests.complete(PRINTER, atBaeren.id(), new PrintResult.Printed())))
			.isTrue();
		assertThat(result.get(5, TimeUnit.SECONDS)).isInstanceOf(PrintResult.Printed.class);
	}

	@Test
	void logoRastersAreCachedPerBusiness(@TempDir Path root) throws Exception {
		// The same file name with different content in each business: a shared cache would hand one the other's logo.
		String ref = "0123456789abcdef0123456789abcdef.png";
		writeLogo(root.resolve("baeren/logos").resolve(ref), 300);
		writeLogo(root.resolve("sonne/logos").resolve(ref), 100);
		var rasters = new LogoRasters(new LogoStore(tenants), tenants);
		Tenant b = tenant("baeren", root);
		Tenant s = tenant("sonne", root);

		var atBaeren = Tenants.call(b, () -> rasters.raster(ref, Printer.PaperWidth.MM80)).orElseThrow();
		var atSonne = Tenants.call(s, () -> rasters.raster(ref, Printer.PaperWidth.MM80)).orElseThrow();

		assertThat(atBaeren.width()).isNotEqualTo(atSonne.width());
	}

	private static BridgeTestPrints.TestDelivery waitForDelivery(BridgeTestPrints tests, Tenant tenant)
			throws InterruptedException {
		for (int i = 0; i < 100; i++) {
			var delivery = Tenants.call(tenant, () -> tests.take(PRINTER));
			if (delivery.isPresent()) {
				return delivery.get();
			}
			Thread.sleep(20);
		}
		throw new AssertionError("no test print for " + tenant.code());
	}

	private static void writeLogo(Path file, int width) throws Exception {
		Files.createDirectories(file.getParent());
		var image = new BufferedImage(width, 50, BufferedImage.TYPE_INT_RGB);
		var g = image.createGraphics();
		g.setColor(Color.BLACK);
		g.fillRect(0, 0, width, 50);
		g.dispose();
		var out = new ByteArrayOutputStream();
		ImageIO.write(image, "png", out);
		Files.write(file, out.toByteArray());
	}

}
