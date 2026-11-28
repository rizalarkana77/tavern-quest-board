# Tavern Quest Board — Gnome Tavern Hackathon (Gno.land)

Papan quest ala tavern RPG sebagai **realm Gno** di testnet **Onyx** (`onyx-1`).
Siapa pun bisa memposting quest dengan reward GNOT testnet yang di-escrow ke
realm; adventurer mengambil quest, mengirim bukti, poster menyetujui, reward
cair otomatis. `Render()` menampilkan papan quest + leaderboard adventurer —
tanpa frontend terpisah.

## Status

- ✅ Realm selesai ditulis + unit test lolos (`gno test`, 4 test).
- ✅ Alur lengkap terbukti dengan transaksi nyata di chain lokal `gnodev`
  (PostQuest → TakeQuest → SubmitProof → ApproveQuest, reward cair ke
  adventurer; bukti tx di `local-test.log`).
- ✅ **Deploy + uji end-to-end di Onyx testnet SELESAI (28 Nov 2026)** —
  realm live, alur quest penuh terbukti, reward 1.000.000 ugnot cair ke
  claimer. Bukti tx di `deploy-test.log` dan tabel di bawah.

## Bukti uji Onyx testnet (onyx-1, 28 Nov 2026)

| Langkah | Tx hash | Height |
|---|---|---|
| Fund claimer dari questgiver (5.000.000 ugnot) | `hm/ioj15yzdLvubJ+JpqhI1B4I0+HEwyXkz0NG5oGEs=` | 1462224 |
| Deploy realm (addpkg) | `+A7Nk8X6Y5GAhGnTZ5rj3ERxG+SJl3XkPoqWDmtf2M4=` | 1462233 |
| PostQuest (escrow 1.000.000 ugnot) | `9pSNZn13fiuPUoNuJbx8+fQ9ocMC99G+CuuIYv4j2JY=` | 1462251 |
| TakeQuest #1 | `2gk3m+1fSlksC19Gw3pCcvZNdFM0qUc6t3tZ2pHwOsw=` | 1462252 |
| SubmitProof #1 | `SrOiBm1btt2berDrSs4zDrBl6R2xz+60+wmCVU2rLXM=` | 1462254 |
| ApproveQuest #1 (reward cair) | `ch0jLI3Cks4Y7doXKFdhZlqGiDow+mGaRcKfxI/0DzM=` | 1462255 |

Saldo akhir: questgiver 91.979.200 ugnot; claimer 5.945.300 ugnot
(5.000.000 awal + 1.000.000 reward − gas). Render papan menampilkan quest
`done`; leaderboard claimer rank 1. UI live:
https://onyx.testnets.gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard

## Arsitektur

Satu realm, tanpa dependensi eksternal:

- **State**: daftar quest (`[]*Quest`), `escrowTotal` (ugnot terkunci),
  leaderboard `completed`/`earned` per alamat.
- **Escrow**: coin ugnot yang dikirim bersama `PostQuest` (`-send`) masuk ke
  alamat realm; jumlahnya dibaca via `unsafe.OriginSend()` dan dicatat
  sebagai reward quest. Payout memakai `banker.NewBanker(BankerTypeRealmSend)`
  dengan pola CEI (state diubah sebelum transfer).
- **Lifecycle**: `open → taken → submitted → done`; `open → cancelled`
  (refund poster); `submitted → taken` (poster menolak bukti).
- **Keamanan**: identitas pemanggil selalu dari `cur.Previous().Address()`
  (bukan parameter), `PostQuest` menolak caller non-EOA
  (`IsUserCall()`), hanya ugnot positif tunggal yang diterima sebagai
  reward, teks user di-sanitize sebelum masuk markdown `Render()`.

### Fungsi crossing

| Fungsi | Siapa | Efek |
|---|---|---|
| `PostQuest(title, desc)` + `-send <n>ugnot` | siapa pun | buat quest, escrow reward |
| `TakeQuest(id)` | bukan poster | ambil quest open |
| `SubmitProof(id, proof)` | pengambil quest | kirim bukti |
| `ApproveQuest(id)` | poster | setujui → reward cair ke adventurer |
| `RejectProof(id)` | poster | tolak bukti → quest kembali taken |
| `CancelQuest(id)` | poster | batalkan quest open → refund |
| `QuestCount()`, `EscrowTotal()` | query | getter |
| `Render(path)` | query | `""` papan, `quest/<id>` detail, `leaderboard` |

## Alamat & path

- Realm (setelah deploy): `gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard`
- Key quest-giver (deployer/poster): `tavern-questgiver` — `g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5`
- Key claimer (adventurer uji): `tavern-claimer` — `g1lp5qjk60ysdgampph8x3ef6d58grftvngd5tvq`
- Keybase proyek: `.gnokey-home/` (password di `.gnokey-home/password.txt`, mode 600; key khusus proyek, bukan burn wallet)
- Network: chainid `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`
- UI setelah deploy: https://onyx.testnets.gno.land/r/g1crdspgq7fctwk7aer7nwdyhtv9el9cqc9xffw5/tavernquestboard

## Bukti uji lokal (gnodev, chain `dev`)

| Langkah | Tx hash | Height |
|---|---|---|
| PostQuest (escrow 1.000.000 ugnot) | `nLexkMvnpp3ty4jcRGWm/ZO7g5Ur2D5V5AaEmlBfdwk=` | 3 |
| TakeQuest #1 | `p+vc4ls53YOPf5AOhZwauMMsXOpgvVfhsniA0Jh6dEM=` | 5 |
| SubmitProof #1 | `8FeISnm9tVgeDTEvnjpBIYhZ+egwyzjKGb7uf8SnyWY=` | 7 |
| ApproveQuest #1 | `Jt8Axj0F3TIj+HecyihtF7LhTQAjrNwzUjDSv1+0ZlI=` | 9 |

Saldo claimer naik tepat 1.000.000 ugnot (dikurangi gas); Render papan +
leaderboard menampilkan quest `done` dan adventurer rank 1. Log lengkap:
`local-test.log`.

## Cara deploy + uji di Onyx

Prasyarat toolchain: `gno`/`gnokey` v1.8.0 (`~/.gno/bin`), `GNOROOT` menunjuk
ke clone `gnolang/gno` v1.8.0 (`~/workspace/tools/gno-src`) karena binary
rilis mencari stdlib di path build-nya.

1. Isi kedua alamat di atas dari faucet https://faucet.gno.land (Onyx Faucet;
   butuh captcha browser — 1 request per alamat cukup untuk deploy + uji).
2. Jalankan forwarder RPC (gnokey tidak bisa TLS langsung ke Onyx dari VM
   ini karena egress proxy; forwarder meneruskan via proxy):
   `python3 scripts/rpc-forwarder.py &` (listen 127.0.0.1:26657).
3. Jalankan `scripts/deploy-and-test.sh` — deploy realm (`addpkg`), lalu
   PostQuest → TakeQuest → SubmitProof → ApproveQuest dengan kedua key,
   cek saldo + Render. Semua output (termasuk tx hash Onyx) masuk
   `deploy-test.log`.

## Test unit

```bash
export GNOROOT=~/workspace/tools/gno-src
cd tavernquestboard && gno test .
```

4 test: lifecycle penuh (escrow → payout → leaderboard), cancel+refund,
reject→resubmit→approve, Render smoke test.
