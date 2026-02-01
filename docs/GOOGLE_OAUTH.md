# Google OAuth (Mail)

## Environment variables

Set these in `.env.local` / `.env.production` for the API:

- `GOOGLE_CLIENT_ID`
- `GOOGLE_CLIENT_SECRET`
- `GOOGLE_REDIRECT_URI` (example: `http://localhost:3000/mail/google/callback`)
- `GOOGLE_SCOPES` (space or comma separated)
  - default: `openid email profile https://www.googleapis.com/auth/gmail.modify`
  - add if needed: `https://www.googleapis.com/auth/gmail.readonly`, `https://www.googleapis.com/auth/gmail.send`

## Flow

1. Frontend requests `/mail/csrf` to get a token.
2. Frontend redirects to `/mail/google?csrf=TOKEN`.
3. Backend validates CSRF, generates PKCE challenge, redirects to Google.
4. Google calls back `/mail/google/callback` with `code` + `state`.
5. Backend validates state, exchanges code for tokens, stores tokens encrypted.
6. User is redirected back to `/mail`.
