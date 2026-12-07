# Debug Dojo API

REST API of the Debug Dojo backend (Express). The machine-readable version is `openapi.yaml`, and the ready-made tests are in `postman/`.

## Quick start with Postman

1. Start the app and port-forward it:
   `kubectl -n dojo port-forward svc/debug-dojo 3000:80`
2. In Postman: **Import** and select `postman/debug-dojo.postman_collection.json` and `postman/debug-dojo.postman_environment.json`.
3. Pick the environment **Debug Dojo (local)** (top right). Change `baseUrl` to `http://localhost:3001` for the Terraform deployment.
4. Run **Auth > Register**, then **Auth > Login**. After that every other request works, because the session cookie is kept.
5. To run everything: **Run collection**, set a delay of 500 ms, then Run.

You can also import `openapi.yaml` into Postman (Import > the file) to get a plain request list without tests, or open it in Swagger UI or Redoc.

If protected requests return 401 after a successful login, check **Cookies** under the Send button for `localhost`. The collection also sends the cookie itself as a fallback.

## Basics

| Item | Value |
|---|---|
| Base URL | `http://localhost:3000` (kubectl/ArgoCD), `http://localhost:3001` (Terraform) |
| Format | JSON in, JSON out. Send `Content-Type: application/json` |
| Auth | HttpOnly session cookie, set by register and login |
| Errors | `{ "error": "message" }` |

### Rate limits
| Scope | Limit |
|---|---|
| Whole API | about 60 requests per minute |
| Register and login | 10 per minute |
| AI endpoints, agent, CTF | separate limits (values set in `server.js`) |

Responses include `RateLimit-Limit`, `RateLimit-Remaining`, `RateLimit-Reset` and `RateLimit-Policy` headers. When exceeded the server answers **429**.

### Status codes
| Code | Meaning |
|---|---|
| 200, 201 | Success, created |
| 400 | Invalid input (the message says what is wrong) |
| 401 | Not logged in, or wrong password |
| 403 | Not allowed yet (for example certificate before all challenges are solved) |
| 404 | Not found, or not a member of the room |
| 409 | Username already taken |
| 429 | Rate limit |
| 503 | Capacity reached, or the AI key is missing |

### Challenge ids
`perm`, `sshkey`, `secret`, `sshd`, `leak`, `brute`, `miner`, `dockerfile`, `trivy`, `deps`, `iam`, `sqli`, `ports`

## Endpoints

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/health` | no | Liveness, uptime, AI on/off |
| POST | `/api/auth/register` | no | Create account and log in |
| POST | `/api/auth/login` | no | Log in |
| POST | `/api/auth/logout` | no | Log out |
| GET | `/api/auth/me` | yes | Current user |
| GET | `/api/progress` | yes | Solved challenges, XP, CTF flags |
| POST | `/api/progress` | yes | Save solved challenges |
| GET | `/api/leaderboard` | no | Top 10 by XP |
| POST | `/api/sensei` | optional | Hint for a challenge |
| POST | `/api/chat` | yes | Chat with Sensei |
| POST | `/api/explain` | yes | Explain an error message |
| POST | `/api/tutor` | yes | Lesson tutor |
| POST | `/api/coach` | yes | Study advice |
| POST | `/api/generate` | yes | Generate a challenge from a topic |
| POST | `/api/agent/step` | yes | Next step of the agent |
| GET | `/api/agent/playbook/{id}` | yes | Demo agent steps (after solving) |
| POST | `/api/ctf/submit` | yes | Submit a flag |
| POST | `/api/certificate` | yes | Issue the certificate |
| GET | `/api/verify/{id}` | no | Check a certificate id |
| GET | `/api/rooms` | yes | My rooms |
| POST | `/api/rooms` | yes | Create a room |
| POST | `/api/rooms/join` | yes | Join with a code |
| GET | `/api/rooms/{code}` | yes | Room members and XP |

Anything else returns `404 {"error":"not found"}`.

### Auth

**Register / Login**
```bash
curl -i -c jar.txt -X POST http://localhost:3000/api/auth/register \
  -H 'Content-Type: application/json' \
  -d '{"username":"asha_01","password":"correct-horse-9"}'
```
- `username`: 3 to 16 characters, lowercase letters, digits or `_`.
- `password`: 8 to 72 characters.
- 201 with the session cookie. 409 if the name is taken. 400 for invalid input. 503 when 5000 users exist.
- Login is the same body on `/api/auth/login`. 401 for a wrong username or password. The server does the same work for unknown users, so response times do not reveal which usernames exist.

Use the cookie on later calls with `-b jar.txt`:
```bash
curl -b jar.txt http://localhost:3000/api/progress
```

### Progress
`GET /api/progress` returns `{ "done": {...}, "xp": 0, "ctf": [] }`.

`POST /api/progress` saves solved challenges and returns `{ "ok": true, "xp": 150 }`. Only the first solve of each challenge counts. The accepted body is validated by `cleanDone()` in `server.js`. Copy a real body from the browser (DevTools > Network) after solving a challenge.

### AI endpoints
All return `{ "answer": "...", "source": "ai" | "local" }`. `local` means the built-in fallback answered (no API key, not logged in, or the model failed).

```bash
curl -b jar.txt -X POST http://localhost:3000/api/explain \
  -H 'Content-Type: application/json' \
  -d '{"text":"bash: ./run.sh: Permission denied"}'
```

| Endpoint | Body |
|---|---|
| `/api/sensei` | `{ "challenge": "perm", "history": ["ls -l"] }` (works without login) |
| `/api/chat` | `{ "challenge": "perm", "messages": [{"role":"user","content":"..."}], "history": [] }` |
| `/api/explain` | `{ "text": "error text, up to 800 characters" }` |
| `/api/tutor` | `{ "lesson": "permissions", "messages": [...], "history": [] }` |
| `/api/coach` | `{ "summary": "10 to 1200 characters" }` |
| `/api/generate` | `{ "topic": "3 to 80 characters" }`, optional `previous` and `problem` (repair mode). 503 when the server has no `GROQ_API_KEY` |

`/api/tutor` can return an empty `answer`. The page then shows its built-in manual.

### Agent
`POST /api/agent/step` with `{ "goal": "3 to 300 characters", "steps": [] }`. The first call sends an empty `steps`. The browser then runs the returned command in its own sandbox and sends the result back in `steps` on the next call. Actions are limited to running a command, writing a file, or finishing. Optional fields: `challenge`, `story`, `mode`.

`GET /api/agent/playbook/{id}` returns the built-in demo steps, only after the user solved that challenge (403 otherwise, 404 for an unknown id).

### CTF
```bash
curl -b jar.txt -X POST http://localhost:3000/api/ctf/submit \
  -H 'Content-Type: application/json' -d '{"id":"<box id>","flag":"flag{...}"}'
```
Returns `{ "correct": true, "points": 20, "xp": 140, "solved": ["..."] }`. Points are awarded once per flag. An unknown `id` returns 400.

### Certificate
`POST /api/certificate` returns `{ name, id, xp, date, total }` once every challenge is solved. Before that it returns 403 with `{ error, solved, total }`.

`GET /api/verify/{id}` is public and always returns 200: `{ "valid": true, "name": "...", "date": "...", "xp": 0 }` or `{ "valid": false }`.

### Rooms
- `POST /api/rooms` with `{ "name": "Class 12B" }` (2 to 40 letters, digits, spaces or `-`) returns 201 `{ "code": "A1B2C3", "name": "..." }`.
- `POST /api/rooms/join` with `{ "code": "A1B2C3" }`. The code is case-insensitive. 404 for an unknown code, 503 when the room has 100 members.
- `GET /api/rooms/{code}` returns `{ code, name, owner, members: [{ user, xp, solved }] }`, sorted by XP. Only members can see a room.

## Not confirmed from the source
These shapes are not visible in the route code, so they are described loosely in `openapi.yaml`:

- the user object returned by register, login and `/api/auth/me`
- the body accepted by `POST /api/progress`
- the response of `/api/agent/step`
- the wrapper of the `/api/generate` response
- the cookie name and the exact limits of the AI, agent and CTF routes

Run the collection once, compare the real responses with the schemas, and tighten them.
