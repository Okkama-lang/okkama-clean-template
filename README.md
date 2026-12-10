# Okkama Clean Template

A cloneable Okkama starter with a CLI and a Web API around the same booking use case. Inspired by [Evrone's Go Clean Template](https://github.com/evrone/go-clean-template), but organized by business area first. This is an example of project structure, not a production booking service.

## Run

Install Okkama **0.7.4** with Blade and Sparrow. No database, API credentials, or containers are necessary.

```sh
git clone https://github.com/Okkama-lang/okkama-clean-template.git
cd okkama-clean-template
blade run -- book 1 600 660
make web                         # 127.0.0.1:8080; stop with Ctrl+C
```

In another terminal:

```sh
curl -fsS http://127.0.0.1:8080/health
curl -i -H 'Content-Type: application/json' -d '{"trainer":1,"start":600,"end":660}' http://127.0.0.1:8080/bookings
curl -fsS http://127.0.0.1:8080/bookings
```

Repeating the POST yields 409. Adjacent slots and overlaps for different trainers are allowed. Start and end are integer minutes in a single example day, not timestamps. State is intentionally in-memory and per process; CLI runs do not persist state or share it with Web. The example listens on loopback and is intentionally unauthenticated.

- `make build` builds four independent Sparrow artifacts (CLI, Web, worker and cron). The current Blade manifest points at CLI only. No unreleased Blade target-selection syntax is needed.
- `make web PORT=8081` changes the Web port.
- `make test` and `make test-interpreter` exercise the booking model, shared use case and real loopback HTTP, including the outbound adapter. No live third-party services are called.

## Worker and scheduled job

- `make worker` runs a producer and a consumer in one process, sends two jobs through a bounded Okkama channel, closes the sending end and waits for the consumer to drain. The consumer calls the same booking use case as Web and CLI.
- `make cron-demo` performs one profile lookup using fixture data and exits. `make cron URL=https://YOUR-DIRECTORY/trainer/ID` reads JSON with `name` and `photo_url`, maps it to a trainer profile and exits. Point this only at a trusted endpoint; it does not download the avatar or persist the profile. The platform scheduler can run the compiled `target/cron.spb` with Sparrow. There is no scheduler inside the process.
- The in-process queue is **not RabbitMQ**, is not durable, and does not carry work between processes. To use a broker, add an inbound `worker/rabbitmq.ok` adapter that decodes deliveries and calls `RegisterBooking`; acknowledge only after committing durable state and define retries, dead-letter handling, and deduplication.

## Where things go

```text
api/openapi.json              # portable OpenAPI contract, separate from routing
src/
├── booking/
│   ├── domain/model.ok       # rules and immutable Schedule successor
│   ├── usecases/
│   │   ├── register.ok       # service that invokes the model
│   │   └── repository.ok     # role owned by the consumer
│   └── store/memory.ok       # implements the repository role
├── partner/
│   ├── usecases/gateway.ok   # role for an outbound API
│   └── gateway/http.ok       # injected HTTP client + configured destination
├── interface/
│   ├── cli/commands.ok       # argv in, result out
│   └── web/booking.ok        # JSON/status mapping and routes
├── trainers/
│   ├── usecases/profile.ok   # typed profile and consumer-owned role
│   └── integrations/directory.ok # translates provider JSON
├── worker/booking.ok        # consumes jobs and calls the use case
└── cmd/
    ├── cli.ok
    ├── web.ok
    ├── worker.ok
    └── cron.ok
```

Each transport calls the same use case. The domain does not import storage, networking, or either transport. Add another business area with its own domain, use cases and adapters once there is real behavior to put there. Keep a domain-specific repository cache near that repository; keep HTTP response caches in the Web adapter. Start common connectivity/config modules only when shared.

The example memory repository call sequence is synchronous and does not suspend between load and save. If adding an asynchronous or shared Postgres repository, do not copy that assumption: implement conditional writes or a transaction that enforces overlap protection, and revalidate on a conflict.

## External APIs, Web sessions and OpenAPI

The included `PartnerGateway`/ `HttpPartner` illustrates how to add calls to another service without coupling the booking model to HTTP. It is exercised by loopback tests and used by the optional cron entry point; Web and CLI startup do not call it. Pass a trusted, configured URL and an owned client from your entry point; do not use an incoming request to choose the destination. Set finite HTTP limits/timeouts and keep credentials outside source control.

OAuth/OIDC is an **extension point, not shipped authentication**. Add browser sessions and the callback under `interface/web/session/`; put provider-specific calls behind an application-owned gateway if another consumer needs them. Use a vetted provider integration, validate the callback and tokens, keep secrets out of source control, and test auth separately. Do not expose this example publicly as-is.

[`api/openapi.json`](api/openapi.json) describes the actual Web routes. Import it into Swagger UI or another OpenAPI viewer if desired; no viewer, client generation or automatic route-to-schema synchronization is bundled.

### Where the next integration belongs

| Example | Consumer contract | Provider-specific adapter |
| --- | --- | --- |
| Fetch a trainer card from another service | `trainers/usecases/profile.ok` (`TrainerProfiles`) | `trainers/integrations/directory.ok` translates HTTP/JSON into a typed card; implemented |
| Verify reCAPTCHA for a Web form | `interface/web/antibot/verifier.ok` | `interface/web/antibot/recaptcha.ok`; suggested extension, not bundled |
| Sign in using an OIDC provider | `interface/web/session/` for websites; expose an application role when other transports need identity | A provider adapter under `interface/web/session/` or the identity feature; not bundled |
| Consume jobs from RabbitMQ | Worker invokes existing application use cases | `worker/rabbitmq.ok`; suggested adapter, not bundled |

For reCAPTCHA, the browser widget obtains a token; the Web layer asks the server-side adapter to verify it before invoking a protected use case. Do not add CAPTCHA to the booking model or require it from CLI. For OIDC, a provider may return a picture claim but it is not automatically a verified download target; the example merely returns the URL as data.

Run the whole local smoke gate with `./scripts/smoke.sh`.
