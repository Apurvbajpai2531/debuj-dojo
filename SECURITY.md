# Security Policy

Debug Dojo is a learning platform for Linux and DevSecOps debugging. It has user
accounts, a simulated shell, CTF challenges, and AI features that call a third-party
LLM API, so we take security reports seriously.

## Supported Versions

Only the latest code on the `main` branch receives security fixes. Please reproduce
any issue against `main` before reporting it.

| Version         | Supported |
| --------------- | --------- |
| `main` (latest) | ✅        |
| Older commits   | ❌        |

## Reporting a Vulnerability

**Please do not open a public issue for security problems.**

Report privately in either way:

1. **GitHub private reporting (preferred):** open the repository's **Security** tab,
   choose **Report a vulnerability**, and fill in the form.
2. **Email:** `YOUR_EMAIL@example.com` with the subject `Debug Dojo security report`.

Please include:

- A description of the issue and its impact
- Steps to reproduce, or a proof of concept
- The affected endpoint, file, or feature
- Your environment (browser, deployment type such as Docker or Kubernetes)

Do not include real credentials or other people's personal data in a report.

## What to Expect

| Step                 | Target time                |
| -------------------- | -------------------------- |
| Acknowledgement      | within 3 days              |
| Initial assessment   | within 7 days              |
| Fix or mitigation    | within 30 days, depending on severity |

We will keep you updated while we work on it. If the report is accepted, we will
fix it, publish a security advisory, and credit you if you want to be named. If we
decline it, we will explain why. Please give us reasonable time to fix an issue
before disclosing it publicly.

## Scope

In scope:

- Authentication and session handling (register, login, logout, cookies)
- Authorization bugs, such as reading or changing another user's progress, rooms,
  or certificates
- Injection, XSS, CSRF, and SSRF in the backend or frontend
- Ways to earn XP, CTF points, or certificates without solving the challenges
- Prompt injection in the AI features (Sensei, Tutor, Coach, Agent, challenge
  generator) that causes data leaks or actions outside the simulated sandbox
- Leaks of server secrets, such as the `GROQ_API_KEY`
- Insecure defaults in the Docker, Kubernetes, and Terraform files

Out of scope:

- **Commands run inside the simulated shell.** The terminal is a simulator, so
  commands like `rm -rf /` only affect the in-browser sandbox. A real escape from
  the sandbox to the server is in scope.
- CTF flags visible in the page source. The flags are part of a learning game.
  If you want a real competition, flags must be moved to the server.
- Default credentials used in local-only setup notes (for example the local
  Grafana `admin` password). Never use them in a real deployment.
- Rate limiting on a local development setup
- Denial of service through very large volumes of traffic
- Findings from automated scanners with no demonstrated impact
- Vulnerabilities in third-party services (Groq, GitHub, and others). Report those
  to the vendor.

## Handling Secrets

- Never commit API keys, passwords, or tokens. Secrets are created in the cluster
  by hand or through environment variables.
- If you find a secret in this repository or its history, report it privately
  using the steps above so we can revoke it.

## Safe Harbor

If you act in good faith, avoid privacy violations and service disruption, and
only test against your own deployment of Debug Dojo, we will not take legal action
against you for your research.
