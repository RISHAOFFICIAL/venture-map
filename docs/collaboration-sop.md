# Venture Map Collaboration SOP

How Risha and Ashton work together on Venture Map. One way of working, so nobody overwrites anybody and main always builds.

## Who we are

| Person | GitHub | Apple team | Role |
| --- | --- | --- | --- |
| Risha | RISHAOFFICIAL, repo owner | Account Holder / Admin | Final say on merges and releases. Owns TestFlight uploads. |
| Ashton | ashtona411, collaborator with push access | Developer | Builds features, reviews Risha's pull requests, tests on TestFlight. |

Repo: https://github.com/RISHAOFFICIAL/venture-map

## Tools we use

- **GitHub** is the shared copy of the code and the history of every change.
- **Xcode's built-in Git** is how we commit, push, pull, and branch. No Terminal needed.
- **App Store Connect** holds the team, signing, and TestFlight.
- **Pull requests** are where code gets reviewed. Code talk happens on the pull request, not in a separate chat.

## Golden rules

1. **Main always builds.** Nothing merges into main unless it builds clean and runs on the simulator.
2. **Nobody commits straight to main.** All work happens on a branch, then goes through a pull request.
3. **Every pull request gets a review.** The other person reads it and approves it before it merges.
4. **Never force push.** If Git complains, stop and sort it out together.
5. **Never commit secrets.** No API keys, passwords, tokens, or certificates in the repo, ever.
6. **Pull before you start.** Every work session starts with pulling the latest main.

## Who is doing what

Nobody starts work that someone else is already doing. The board is how we know.

- **The board is the source of truth.** Every task lives on the GitHub project board as an issue, in one of three columns: To do, In progress, Done.
- **Claim it before you start it.** Pick a task, assign it to yourself, and move it to In progress before you write any code.
- **Check the board first.** Before starting anything, look at In progress. If someone is already on it, pick something else or ask them.
- **One person per task.** If a task needs two people, split it into two issues first.
- **Move it to Done when the pull request merges**, not before.

### Notifications

- Both of us watch the repo on GitHub (Watch, All Activity) and keep the GitHub mobile app installed, so pushes, pull requests, and assignments send a notification.
- Muse watches the repo and tells Risha in chat when Ashton pushes a branch, opens a pull request, or finishes work, so nothing happens quietly.
- If you pick up a task, say so in the issue with a short comment, so there is a record even if a notification is missed.

## Daily workflow

1. Open Xcode and pull the latest `main` (Source Control menu, Pull).
2. Create a branch for the work (see naming below).
3. Make your changes. Commit often, in small pieces, with a clear message each time.
4. Push your branch to GitHub.
5. Open a pull request from your branch into `main`.
6. The other person reviews it, tries it, and approves it or asks for changes.
7. Merge the pull request, then delete the branch.
8. Pull the latest `main` again so your copy is current.

## Branch names

Use your name plus a short description, all lowercase with dashes:

- `risha/save-button-fix`
- `ashton/event-search`
- `risha/map-pins`

One branch per task. If the task changes halfway, finish it or close it before starting a new branch.

## Commit messages

Short, clear, present tense. Say what the change does, not just what file it touches.

Good:

- `Add SwiftData saving for events`
- `Fix map pins not showing after reload`
- `Add location permission message`

Avoid:

- `Fixes`
- `Update`
- `WIP stuff`

## Pull requests

Keep them small. One task per pull request. A pull request that touches everything is hard to review and easy to break.

Every pull request should say:

- What changed and why
- How to test it (which screen, which buttons)
- Anything the reviewer should watch for

### Review checklist

Before approving, the reviewer checks:

- [ ] It builds clean in Xcode with no new warnings
- [ ] It runs on the simulator and the changed screen works
- [ ] No leftover debug prints, test code, or commented-out blocks
- [ ] No secrets, keys, or passwords added
- [ ] The change does what the pull request says it does

If something needs fixing, comment on the exact line and say what to change. The author fixes it on the same branch and pushes again. No new pull request needed.

## Merge conflicts

A conflict means you both changed the same lines. It is normal, not a mistake.

1. Do not force push or delete the other person's work.
2. Pull the latest `main` into your branch. Xcode shows the conflicting lines side by side.
3. Pick the right version, or combine both if both are needed.
4. Build and run to make sure the merge works, then push.

If a conflict is confusing, talk it through before resolving it. Two minutes of talking beats an hour of undoing.

## TestFlight and releases

- Only Risha archives and uploads builds to App Store Connect. She is the Account Holder.
- Ashton tests each build on his phone through TestFlight and reports issues on GitHub or in the pull request.
- Bump the build number for every new TestFlight upload. Version number changes only when Risha says so.
- A build goes to TestFlight only from `main`, never from a feature branch.

## Signing

Automatic signing with the Lexis Sapphire Studio team. Ashton is already a Developer on the team, so he can build and run with the same signing. If signing breaks, check the team selection in the project settings before changing anything else.

## When you get stuck

- Stuck for more than 30 minutes: ask. Post the error and what you already tried.
- Code question: ask on the pull request so the answer stays with the code.
- Quick question: your normal chat is fine.
- Never sit blocked in silence. A short question now saves a lost afternoon.

## Changing this SOP

If a rule is not working, say so and we update this file together. The SOP lives in the repo so the current version is always the one on GitHub.
