// Suggests a business code while the name is typed, until the visitor changes the code.
(function () {
	const name = document.getElementById('businessName');
	const code = document.getElementById('code');
	let own = code.value !== '';
	let timer;
	code.addEventListener('input', function () {
		own = code.value !== '';
	});
	name.addEventListener('input', function () {
		clearTimeout(timer);
		timer = setTimeout(async function () {
			const typed = name.value;
			if (own) {
				return;
			}
			try {
				const response = await fetch('/register/code?name=' + encodeURIComponent(typed));
				const suggestion = (await response.json()).code;
				if (!own && name.value === typed) {
					code.value = suggestion;
				}
			} catch (e) {
				// Without a suggestion the visitor types the code.
			}
		}, 300);
	});
})();
