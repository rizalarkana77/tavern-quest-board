# DoraHacks submission draft — Gnome Tavern Hackathon by Gno.land (NOT submitted)

**Project name:** Tavern Quest Board

**Tagline:** An RPG tavern quest board as a Gno realm on the Onyx testnet — post a quest with escrowed GNOT, an adventurer completes it, the reward pays out automatically. No frontend needed: the realm renders its own UI.

## What it does

Tavern Quest Board is a single Gno realm (`tavernquestboard`) that runs a
complete quest marketplace on-chain:

- **PostQuest(title, desc)** with GNOT attached — the reward is escrowed in
  the realm (`unsafe.OriginSend()`), so the poster cannot renege.
- **TakeQuest(id)** — any adventurer except the poster takes an open quest.
- **SubmitProof(id, proof)** — the adventurer submits evidence of completion.
- **ApproveQuest(id)** — the poster approves; the escrowed reward is paid out
  to the adventurer automatically (banker realm-send, checks-effects-
  interactions ordering).
- **RejectProof / CancelQuest** — reject returns the quest to "taken";
  cancelling an open quest refunds the poster.
- **Render()** — the realm serves its own markdown UI: quest board, quest
  detail pages, and an adventurer leaderboard (completed count + GNOT earned).

Security notes: caller identity always comes from `cur.Previous().Address()`
(never a parameter), non-EOA callers are rejected on PostQuest, only a single
positive ugnot coin is accepted as reward, and user text is sanitized before
entering the Render() markdown.

## Live on Onyx testnet (onyx-1)

- Realm: `gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard`
- UI: https://onyx.testnets.gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard
- Full quest flow proven end-to-end on 28 Nov 2026: deploy (height 1462233)
  → PostQuest with 1,000,000 ugnot escrow (1462251) → TakeQuest (1462252) →
  SubmitProof (1462254) → ApproveQuest, reward paid to the claimer
  (1462255). Final balances: questgiver 91,979,200 ugnot; claimer
  5,945,300 ugnot (5,000,000 start + 1,000,000 reward − gas).

## How we built it

Pure Gno, one realm, zero external dependencies. 4 unit tests (`gno test`)
cover the full lifecycle (escrow → payout → leaderboard), cancel+refund,
reject→resubmit→approve, and a Render smoke test. The same flow was first
proven on a local `gnodev` chain, then deployed and re-proven on Onyx.

## Links to fill at submit time

- GitHub repo: (push ~/workspace/hackathons/gnome-tavern first)
- Demo: the live Onyx UI link above (no setup needed — open and read the board)

## Notes

- Deadline: 18 Dec 2026, 08:00 WIB.
