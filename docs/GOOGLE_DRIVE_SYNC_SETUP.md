# Google Drive Cloud Sync Setup (`appDataFolder`) — Endriam v2.3.0+16

Endriam uses Android's native **Sign in with Google** and the **Google Drive v3 `appDataFolder`** API to save `endriam_backup.json` in a hidden, app-private folder in your Google Drive (100% free, zero servers, zero `google-services.json` required).

## One-Time Google Cloud Console Setup (3 Minutes)

1. **Create / Open a Project:** Go to [Google Cloud Console](https://console.cloud.google.com/) and create a project named `Endriam`.
2. **Enable Google Drive API:** Go to **APIs & Services → Library**, search for **Google Drive API**, and click **Enable**.
3. **Configure OAuth Consent Screen (Google Auth Platform → Branding / Audience):**
   - Choose **External** (free for personal Gmail accounts).
   - App name: `Endriam`, support email: your Gmail.
   - Under **Scopes**, add `https://www.googleapis.com/auth/drive.appdata`.
   - Under **Test users**, add your Gmail address (keep Publishing Status in **Testing** — completely free and works indefinitely for your account).
4. **Create Android OAuth 2.0 Client ID:**
   - Go to **APIs & Services → Credentials → + Create Credentials → OAuth client ID**.
   - Application type: **Android**.
   - **Package name:** `com.endriam.app`
   - **SHA-1 certificate fingerprint:**
     ```
     CF:D2:87:4C:D6:39:08:17:31:80:ED:BF:57:D6:C4:86:9F:98:33:52
     ```
   - Click **Create**.

## Using It in Endriam
1. Open **Settings → Cloud Sync → Google Drive**.
2. Tap **Sign in**, pick your Google account, and allow private app-folder access.
3. Tap **Backup to Drive** anytime (updates `endriam_backup.json` in-place), or **Restore** on a new phone.
