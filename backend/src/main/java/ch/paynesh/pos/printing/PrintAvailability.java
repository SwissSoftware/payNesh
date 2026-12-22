package ch.paynesh.pos.printing;

import java.util.Collection;
import java.util.List;

import org.springframework.stereotype.Component;

/**
 * Whether the tickets of some menu items can be printed now (spec self-ordering, "Self-ordering availability"; change
 * self-ordering, design D6): every active ticket printer their categories go to must not be offline. A USB printer is
 * offline when its print bridge has not reported within the bridge timeout. On hosted installations no printer
 * address is contacted, so network printers count as offline until they print through a bridge
 * ({@code bridge-network-printers}). Items of categories without a printer need nothing.
 */
@Component
public class PrintAvailability {

	private final PrinterRepository printers;

	private final PrinterStatusMonitor monitor;

	private final DirectPrinting direct;

	public PrintAvailability(PrinterRepository printers, PrinterStatusMonitor monitor, DirectPrinting direct) {
		this.printers = printers;
		this.monitor = monitor;
		this.direct = direct;
	}

	/** The names of the active ticket printers of {@code menuItemIds} that are offline, empty if all can print. */
	public List<String> offlinePrinters(Collection<Long> menuItemIds) {
		return printers.ticketPrintersByItem(menuItemIds)
			.values()
			.stream()
			.flatMap(List::stream)
			.filter(Printer::active)
			.filter(this::offline)
			.map(Printer::name)
			.distinct()
			.toList();
	}

	private boolean offline(Printer printer) {
		if (!direct.enabled() && printer.connection() != Printer.Connection.USB) {
			return true;
		}
		return monitor.status(printer).state() == PrinterState.OFFLINE;
	}

}
