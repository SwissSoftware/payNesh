package ch.paynesh.portal.mail;

import org.springframework.web.util.HtmlUtils;

/** Subject and plain text of an e-mail. */
public record Mail(String subject, String body) {

	/**
	 * The text as simple HTML: paragraphs and, for lines that are an address of our own domain, links. Nothing a
	 * visitor typed becomes a link or markup, and nothing is loaded from elsewhere (design D9).
	 */
	public String html(String domain) {
		var html = new StringBuilder("<!doctype html><html><body style=\"font-family:sans-serif\">");
		for (String paragraph : body.strip().split("\n{2,}")) {
			html.append("<p>");
			String separator = "";
			for (String line : paragraph.split("\n")) {
				String text = HtmlUtils.htmlEscape(line, "UTF-8");
				boolean link = line.matches("https://([a-z0-9-]+\\.)?" + domain.replace(".", "\\.") + "/\\S*");
				html.append(separator).append(link ? "<a href=\"" + text + "\">" + text + "</a>" : text);
				separator = "<br>";
			}
			html.append("</p>");
		}
		return html.append("</body></html>").toString();
	}

}
