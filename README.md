# Pexels API Photo Gallery

A small Rails 7 app that talks to the [Pexels API](https://www.pexels.com/api/)
so you can browse your Pexels collections on the open web.

Built as the capstone for The Odin Project's
[API lesson](https://www.theodinproject.com/lessons/ruby-on-rails-pexels-api).

## Stack

- Ruby 2.7.8 (see `.tool-versions`)
- Rails 7.0.10
- [HTTParty](https://github.com/jnunemaker/httparty) for the API client
- Plain CSS (no Tailwind build step required for these two views)
- Bundler installed into `vendor/bundle`

## Setup

```bash
# 1. Install Ruby (via asdf, see .tool-versions)
asdf install

# 2. Install gems into vendor/bundle
bundle config set --local path 'vendor/bundle'
bundle install

# 3. Configure your Pexels API key — pick ONE of the two:
#    (a) environment variable (handy for local dev)
PEXELS_API_KEY=your-key-here bin/rails server
#    (b) encrypted credentials (recommended, more secure for prod)
bin/rails credentials:edit
#        under `pexels:` add a nested `api_key:` line
```

## Run

```bash
DISABLE_SPRING=1 bundle exec rails server
# → http://127.0.0.1:3000
```

> **Note:** `DISABLE_SPRING=1` is required in this sandbox because the Spring
> socket path (`/run/user/...`) does not exist. On any normal machine you can
> drop it.

## How it works

- `StaticPagesController` (`app/controllers/static_pages_controller.rb`)
  exposes `home` (the form) and `show` (the gallery).
- The form POSTs the collection ID to `POST /collections` (which routes to
  `show`).
- `PexelsClient` (`app/services/pexels_client.rb`) is a thin HTTParty wrapper
  that hits the documented
  [Pexels API endpoints](https://www.pexels.com/api/documentation/) and
  injects the API key on every request from
  `config/initializers/pexels.rb`.
- Errors from Pexels (invalid key, network issues, 4xx/5xx) bubble up as
  `PexelsClient::Error` and are turned into flash messages in the UI.

## Get a collection ID

1. Go to https://www.pexels.com/.
2. Click the heart icon on photos to add them to a collection.
3. Open your collection — the URL will look like
   `https://www.pexels.com/collections/my-title-adkmjqz/`.
4. The trailing slug (`adkmjqz` in the example) is what the form wants.

## Repo layout highlights

```
app/
  controllers/static_pages_controller.rb   # only controller
  services/pexels_client.rb                # external-API client
  views/static_pages/{home,show}.html.erb  # the two pages
  views/layouts/application.html.erb       # shell + flash
config/
  initializers/pexels.rb                   # reads the API key once
  routes.rb                                # routes
```

- Deployment instructions

- ...
