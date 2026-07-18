const uuid = document.getElementById('uuid').textContent.trim();

console.log(uuid);

async function waitLogin() {
    try {
        const response = await fetch(`/api/wait/${uuid}`);
        const result = await response.json();

        if (result.success) {
            location.href = "/api/dashboard";
        } else {
            alert("QR-Code timeout");
            location.reload();
        }
    } catch (err) {
        console.error(err);
    }
}

waitLogin();