package ch.paynesh.pos.business;

import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Supplier;

import org.springframework.stereotype.Component;

/**
 * Creates every {@link PerBusiness} of the application, so that the state of a business can be dropped in one place
 * when it is removed or stops running (change share-hosted-backend, design D6).
 */
@Component
public class PerBusinessState {

	private final CurrentBusiness current;

	private final List<PerBusiness<?>> all = new CopyOnWriteArrayList<>();

	public PerBusinessState(CurrentBusiness current) {
		this.current = current;
	}

	public <T> PerBusiness<T> create(Supplier<T> factory) {
		var state = new PerBusiness<>(current, factory);
		all.add(state);
		return state;
	}

	/** Forgets all in-memory state of business {@code code}. */
	public void drop(String code) {
		all.forEach(state -> state.drop(code));
	}

}
