<#--
  The frame of every HTML e-mail Keycloak sends. Mail clients drop much
  of CSS, so the styles sit on the elements; the <style> block only
  colours the links inside the message texts. Colours are the web app's
  light ones (web/src/app.css) with the default primary colour, jade.
-->
<#macro emailLayout>
<!DOCTYPE html>
<html lang="${locale.language}" dir="${(ltr)?then('ltr','rtl')}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<style>
  .schplitt-body a { color: #1f6f5c; font-weight: 600; }
  .schplitt-body p { margin: 0 0 16px; }
  .schplitt-body p:last-child { margin-bottom: 0; }
</style>
</head>
<body style="margin:0;padding:0;background-color:#fbfbf8;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color:#fbfbf8;">
  <tr>
    <td align="center" style="padding:32px 16px;">
      <!--[if mso]><table role="presentation" width="560" cellpadding="0" cellspacing="0" border="0"><tr><td><![endif]-->
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;">
        <tr>
          <td style="padding:0 4px 20px;font-family:'Bricolage Grotesque',ui-sans-serif,system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;font-size:32px;font-weight:800;letter-spacing:-0.5px;color:#1d2321;">
            <#-- The mark from this theme's resources (a PNG: mail clients
                 show no SVG), by Keycloak's public address. url is there
                 only for mails sent while handling a request. -->
            <#if url?? && url.resourcesUrl??><img src="${url.resourcesUrl}/img/mark.png" width="40" height="40" alt="" style="display:inline-block;width:40px;height:40px;border:0;vertical-align:middle;margin:0 10px 0 0;"></#if><span style="vertical-align:middle;">${realmName}</span>
          </td>
        </tr>
        <tr>
          <td class="schplitt-body" style="background-color:#ffffff;border:1px solid #dde1dc;border-radius:16px;padding:24px 28px;font-family:ui-sans-serif,system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;font-size:16px;line-height:1.5;color:#1d2321;">
            <#nested>
          </td>
        </tr>
      </table>
      <!--[if mso]></td></tr></table><![endif]-->
    </td>
  </tr>
</table>
</body>
</html>
</#macro>
