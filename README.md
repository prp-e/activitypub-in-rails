# ActivityPub in Rails

A text-only Rails microblog. Sign up with a username and email, then publish
public posts of up to 500 characters. Your profile shows the address someone
can follow from Mastodon.

## Run locally

Install PostgreSQL and make sure it accepts local connections. On the machine
this app was built on, RVM Ruby 4.0.5 and PostgreSQL on 127.0.0.1:5432 are
already available.

```sh
rvm use 4.0.5
bundle install
bin/rails db:prepare
bin/rails server -b 127.0.0.1 -p 3000
```

Open [localhost:3000](http://localhost:3000). Development and test use separate
databases. The local database role defaults to `prp-e` with an empty password.
Set `PGHOST`, `PGPORT`, `PGUSER`, or `PGPASSWORD` to override those settings.

## Try it with Mastodon

Install the [native cloudflared client](https://developers.cloudflare.com/tunnel/downloads/),
then start a [Cloudflare Quick Tunnel](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/)
in its own terminal.

Run `command -v cloudflared` to check which executable your shell selects. If
it points into an NVM directory, your shell is selecting the npm wrapper. Use
the native executable's full path in the command below, such as
`/usr/local/bin/cloudflared` on macOS with Intel Homebrew.

```sh
cloudflared tunnel --url http://127.0.0.1:3000
```

Set `ACTIVITYPUB_ORIGIN` to the exact HTTPS origin printed by cloudflared,
then start or restart Rails in a second terminal. Use the same origin when
starting the delivery worker in a third terminal.

```sh
# Rails terminal
export ACTIVITYPUB_ORIGIN=https://your-assigned-host.trycloudflare.com
bin/rails server -b 127.0.0.1 -p 3000
```

```sh
# Worker terminal
export ACTIVITYPUB_ORIGIN=https://your-assigned-host.trycloudflare.com
bin/rails activity_pub:deliver
```

1. Create your Rails account, open its profile, and copy the full
   `@username@host` address.
2. Search for that address in Mastodon and follow the profile. Wait for the
   follow to complete.
3. Publish a new post in Rails. Look for it in your Mastodon home timeline.
   You can also paste the post's public HTTPS permalink into Mastodon search.

The hostname forms part of every actor and post ID. A new Quick Tunnel changes
these identities, so expect to follow the new handle again. Use a stable HTTPS
origin and a stable database for longer-lived federation. Production uses
`DATABASE_URL` and your Rails credentials or `SECRET_KEY_BASE`. Configure your
mail delivery separately if you want to send Devise password-reset emails.

This app publishes public Notes, accepts remote follows and unfollows, and
delivers new posts to followers. Following remote accounts, importing their
timelines, and federated replies and reactions are outside its scope.

## Tests

```sh
bin/rails test
```

The test suite covers signup, posting, WebFinger, ActivityPub documents,
HTTP signature verification, and the Follow → Accept → Create → Undo flow.
