package ch.paynesh.pos.printing;

/** Lets tests outside this package simulate a print bridge that polled and reported its printer ready. */
public final class BridgePolls {

	private BridgePolls() {
	}

	public static void ready(PrinterStatusMonitor monitor, long printerId) {
		monitor.bridgeReported(printerId, PrinterState.READY, null);
	}

	public static void reported(PrinterStatusMonitor monitor, long printerId, PrinterState state) {
		monitor.bridgeReported(printerId, state, null);
	}

}
