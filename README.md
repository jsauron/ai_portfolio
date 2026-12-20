# AI Portfolio

Personal portfolio and playground for **production-style GenAI features**, built as a single Rails 8 app.
Each demo is a real, usable feature with its own guardrails, not a notebook.

## Demos

### 🛍️ Shopping assistant agent (`/assistant`)
A conversational agent over a product catalog and demo orders.
- Intent detection, then **tool routing** to dedicated query services (catalog search, order lookup, budget matching)
- Spelling-tolerant catalog search and response formatting layer
- Catalog and demo orders are editable from the UI to test the agent live

### 📋 AI project framing + RAG benchmark (`/cadrage-ecommerce`)
Helps frame a B2B e-commerce AI project and recommends a solution.
- **RAG** over official vendor documentation: PDF ingestion, chunking with `tiktoken`, embeddings stored in **pgvector** (`neighbor`)
- Benchmarks candidate solutions against the client's needs and returns a grounded recommendation

### 🏙️ Urban Assist (`/urban-assist`)
Chat assistant over French real-estate open data (DVF).
- Aggregates prices, rents and trends per town, answers in natural language (Markdown rendering)
- Persistent chats, favorites, configurable context window

### 🎬 CinéMap (`/cinemap`)
Interactive world map of movies released in a given year, with where to stream them in France (TMDB + Mapbox).

## Guardrails for public AI endpoints

- Per-session, per-IP and app-wide **daily LLM quotas**
- **Rate limiting** with `rack-attack` and **Cloudflare Turnstile** on AI endpoints
- `secure_headers`, `brakeman` and `bundler-audit` in CI
- Works with an OpenAI key **or** a GitHub Models token (RubyLLM switches provider automatically)

## Stack

Ruby on Rails 8.1 · PostgreSQL + pgvector · RubyLLM · OpenAI / GitHub Models · Hotwire (Turbo, Stimulus) · Solid Queue / Cache / Cable · RSpec · Docker · Kamal / Render

## Run locally

```sh
bundle install
cp .env.example .env   # fill OPENAI_API_KEY, TMDB_API_KEY, MAPBOX_ACCESS_TOKEN, HASHID_SALT
bin/rails db:prepare
bin/dev
```

Then open http://localhost:3000. Without `TURNSTILE_*` keys, the captcha is disabled locally.

```sh
bundle exec rspec   # tests
```

## Author

[Jeanne Sauron](https://github.com/jsauron) · AI Solutions Engineer · [LinkedIn](https://www.linkedin.com/in/jeanne-sauron/)
