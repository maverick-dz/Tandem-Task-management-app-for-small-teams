from fastapi import APIRouter, HTTPException
from fastapi.responses import HTMLResponse

from app.schemas._validators import INVITE_CODE_PATTERN

router = APIRouter(include_in_schema=False)

RESET_PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="no-referrer">
<title>Reset your Tandem password</title>
<style>
body{font-family:system-ui,sans-serif;max-width:28rem;margin:3rem auto;padding:0 1rem;line-height:1.5}
a.button{display:inline-block;padding:.8rem 1.4rem;border-radius:.6rem;background:#1f6f5c;color:#fff;text-decoration:none}
</style></head>
<body>
<h1>Reset your password</h1>
<p id="msg">Opening the Tandem app…</p>
<p><a id="open" class="button" href="#">Open Tandem</a></p>
<p><small>The link works once and expires after 30 minutes. If the app does not open,
make sure Tandem is installed on this phone, then tap the link in the email again.</small></p>
<script>
(function () {
  var m = /^#token=([A-Za-z0-9_-]{16,256})$/.exec(location.hash);
  var open = document.getElementById("open");
  var msg = document.getElementById("msg");
  if (!m) {
    msg.textContent = "This link is not valid. Request a new one in the app.";
    open.style.display = "none";
    return;
  }
  var link = "tandem://reset?token=" + m[1];
  open.href = link;
  setTimeout(function () { location.href = link; }, 300);
})();
</script></body></html>"""


@router.get("/reset", response_class=HTMLResponse)
async def reset_page() -> HTMLResponse:
    return HTMLResponse(
        RESET_PAGE, headers={"Referrer-Policy": "no-referrer", "Cache-Control": "no-store"}
    )


JOIN_PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Join a team on Tandem</title>
<style>
body{font-family:system-ui,sans-serif;max-width:28rem;margin:3rem auto;padding:0 1rem;line-height:1.5}
a.button{display:inline-block;padding:.8rem 1.4rem;border-radius:.6rem;background:#1f6f5c;color:#fff;text-decoration:none}
</style></head>
<body>
<h1>Join a team on Tandem</h1>
<p>Your invite code is <strong>__CODE__</strong></p>
<p><a class="button" href="tandem://join?code=__CODE__">Open Tandem</a></p>
<p><small>If nothing happens, install Tandem, then choose "Join a team" and type the code.</small></p>
</body></html>"""


@router.get("/join/{code}", response_class=HTMLResponse)
async def join_page(code: str) -> HTMLResponse:
    code = code.upper()
    # Only a well-formed code is ever written into the page.
    if not INVITE_CODE_PATTERN.fullmatch(code):
        raise HTTPException(status_code=404)
    return HTMLResponse(JOIN_PAGE.replace("__CODE__", code))
