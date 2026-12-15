package ch.paynesh.portal.support;

import java.io.BufferedReader;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.UncheckedIOException;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

import jakarta.mail.MessagingException;
import jakarta.mail.Multipart;
import jakarta.mail.Part;
import jakarta.mail.internet.MimeMessage;

/** Just enough SMTP to receive what the portal sends, and to refuse it on request. */
public class FakeSmtpServer implements AutoCloseable {

	/** A received e-mail. */
	public record Received(String to, String from, String subject, String text, String html) {
	}

	private final ServerSocket socket;

	private final List<Received> received = new CopyOnWriteArrayList<>();

	private volatile boolean refusing;

	public FakeSmtpServer() {
		try {
			socket = new ServerSocket(0, 10, InetAddress.getLoopbackAddress());
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
		Thread.ofVirtual().start(this::accept);
	}

	public int port() {
		return socket.getLocalPort();
	}

	public List<Received> received() {
		return received;
	}

	public void refuse(boolean refuse) {
		refusing = refuse;
	}

	public void reset() {
		refusing = false;
		received.clear();
	}

	private void accept() {
		while (!socket.isClosed()) {
			try (Socket client = socket.accept()) {
				serve(client);
			}
			catch (IOException | MessagingException ex) {
				// The client sees the closed connection.
			}
		}
	}

	private void serve(Socket client) throws IOException, MessagingException {
		var in = new BufferedReader(new InputStreamReader(client.getInputStream(), StandardCharsets.ISO_8859_1));
		reply(client, "220 fake");
		for (String line = in.readLine(); line != null; line = in.readLine()) {
			String command = line.toUpperCase(java.util.Locale.ROOT);
			if (command.startsWith("RCPT") && refusing) {
				reply(client, "451 try again later");
			}
			else if (command.equals("DATA")) {
				reply(client, "354 go on");
				var data = new StringBuilder();
				for (String d = in.readLine(); d != null && !d.equals("."); d = in.readLine()) {
					data.append(d.startsWith("..") ? d.substring(1) : d).append("\r\n");
				}
				received.add(parse(data.toString()));
				reply(client, "250 ok");
			}
			else if (command.equals("QUIT")) {
				reply(client, "221 bye");
				return;
			}
			else {
				reply(client, "250 ok");
			}
		}
	}

	private static void reply(Socket client, String line) throws IOException {
		client.getOutputStream().write((line + "\r\n").getBytes(StandardCharsets.US_ASCII));
	}

	private static Received parse(String data) throws MessagingException, IOException {
		var message = new MimeMessage(null, new ByteArrayInputStream(data.getBytes(StandardCharsets.ISO_8859_1)));
		return new Received(message.getAllRecipients()[0].toString(), message.getFrom()[0].toString(),
				message.getSubject(), part(message, "text/plain"), part(message, "text/html"));
	}

	private static String part(Part part, String type) throws MessagingException, IOException {
		if (part.isMimeType(type)) {
			return part.getContent().toString().replace("\r\n", "\n");
		}
		if (part.getContent() instanceof Multipart parts) {
			for (int i = 0; i < parts.getCount(); i++) {
				String found = part(parts.getBodyPart(i), type);
				if (found != null) {
					return found;
				}
			}
		}
		return null;
	}

	@Override
	public void close() throws IOException {
		socket.close();
	}

}
