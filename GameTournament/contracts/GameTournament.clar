;; GameTournament - Competitive Gaming Tournament Platform
;; Prize pools, matchmaking, leaderboards, and tournament management

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-tournament-full (err u103))
(define-constant err-tournament-started (err u104))
(define-constant err-invalid-score (err u105))
(define-constant err-already-registered (err u106))

(define-data-var next-tournament-id uint u1)
(define-data-var next-match-id uint u1)
(define-data-var total-prize-pool uint u0)

(define-map tournaments
  uint
  {
    organizer: principal,
    name: (string-ascii 128),
    game-type: (string-ascii 64),
    max-players: uint,
    entry-fee: uint,
    prize-pool: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 16),
    winner: (optional principal),
    created-at: uint
  }
)

(define-map tournament-participants
  {tournament-id: uint, player: principal}
  {
    registered-at: uint,
    seed: uint,
    eliminated: bool,
    final-rank: (optional uint)
  }
)

(define-map matches
  uint
  {
    tournament-id: uint,
    round: uint,
    player1: principal,
    player2: principal,
    winner: (optional principal),
    score1: uint,
    score2: uint,
    completed: bool,
    played-at: (optional uint)
  }
)

(define-map player-stats
  principal
  {
    tournaments-played: uint,
    tournaments-won: uint,
    total-earnings: uint,
    win-rate: uint,
    current-elo: uint
  }
)

(define-map leaderboard-entries
  {game-type: (string-ascii 64), player: principal}
  {
    points: uint,
    wins: uint,
    losses: uint,
    rank: uint
  }
)

(define-map prize-distributions
  {tournament-id: uint, rank: uint}
  uint
)

(define-public (create-tournament
    (name (string-ascii 128))
    (game-type (string-ascii 64))
    (max-players uint)
    (entry-fee uint)
    (start-block uint)
    (duration-blocks uint))
  (let ((tournament-id (var-get next-tournament-id)))
    (asserts! (> max-players u1) err-invalid-score)
    (asserts! (> start-block block-height) err-tournament-started)

    (map-set tournaments tournament-id {
      organizer: tx-sender,
      name: name,
      game-type: game-type,
      max-players: max-players,
      entry-fee: entry-fee,
      prize-pool: u0,
      start-block: start-block,
      end-block: (+ start-block duration-blocks),
      status: "registration",
      winner: none,
      created-at: block-height
    })

    (var-set next-tournament-id (+ tournament-id u1))

    (print {event: "tournament-created", tournament-id: tournament-id, organizer: tx-sender})
    (ok tournament-id)
  )
)

(define-public (register-for-tournament (tournament-id uint))
  (let (
    (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
  )
    (asserts! (is-eq (get status tournament) "registration") err-tournament-started)
    (asserts! (is-none (map-get? tournament-participants {tournament-id: tournament-id, player: tx-sender})) err-already-registered)

    (map-set tournament-participants {tournament-id: tournament-id, player: tx-sender} {
      registered-at: block-height,
      seed: u0,
      eliminated: false,
      final-rank: none
    })

    (map-set tournaments tournament-id
      (merge tournament {prize-pool: (+ (get prize-pool tournament) (get entry-fee tournament))}))

    (var-set total-prize-pool (+ (var-get total-prize-pool) (get entry-fee tournament)))

    (print {event: "player-registered", tournament-id: tournament-id, player: tx-sender})
    (ok true)
  )
)

(define-public (start-tournament (tournament-id uint))
  (let ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) "registration") err-tournament-started)
    (asserts! (>= block-height (get start-block tournament)) err-tournament-started)

    (map-set tournaments tournament-id (merge tournament {status: "active"}))

    (print {event: "tournament-started", tournament-id: tournament-id})
    (ok true)
  )
)

(define-public (submit-match-result
    (match-id uint)
    (score1 uint)
    (score2 uint))
  (let ((match (unwrap! (map-get? matches match-id) err-not-found)))
    (asserts! (not (get completed match)) err-tournament-started)

    (let ((winner-principal (if (> score1 score2) (get player1 match) (get player2 match))))
      (map-set matches match-id
        (merge match {
          winner: (some winner-principal),
          score1: score1,
          score2: score2,
          completed: true,
          played-at: (some block-height)
        }))

      (update-player-elo (get player1 match) (get player2 match) (> score1 score2))

      (print {event: "match-completed", match-id: match-id, winner: winner-principal})
      (ok winner-principal)
    )
  )
)

(define-public (distribute-prizes (tournament-id uint))
  (let ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) "active") err-tournament-started)
    (asserts! (>= block-height (get end-block tournament)) err-tournament-started)

    (map-set tournaments tournament-id (merge tournament {status: "completed"}))

    (print {event: "prizes-distributed", tournament-id: tournament-id, prize-pool: (get prize-pool tournament)})
    (ok true)
  )
)

(define-public (claim-prize (tournament-id uint))
  (let (
    (tournament (unwrap! (map-get? tournaments tournament-id) err-not-found))
    (participant (unwrap! (map-get? tournament-participants {tournament-id: tournament-id, player: tx-sender}) err-not-found))
  )
    (asserts! (is-eq (get status tournament) "completed") err-tournament-started)

    (match (get final-rank participant)
      rank (let ((prize-amount (default-to u0 (map-get? prize-distributions {tournament-id: tournament-id, rank: rank}))))
        (let ((player (default-to
              {tournaments-played: u0, tournaments-won: u0, total-earnings: u0, win-rate: u0, current-elo: u1000}
              (map-get? player-stats tx-sender))))
          (map-set player-stats tx-sender
            (merge player {total-earnings: (+ (get total-earnings player) prize-amount)}))
        )
        (print {event: "prize-claimed", tournament-id: tournament-id, player: tx-sender, amount: prize-amount})
        (ok prize-amount)
      )
      err-not-found
    )
  )
)

(define-public (cancel-tournament (tournament-id uint))
  (let ((tournament (unwrap! (map-get? tournaments tournament-id) err-not-found)))
    (asserts! (is-eq (get organizer tournament) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status tournament) "registration") err-tournament-started)

    (map-set tournaments tournament-id (merge tournament {status: "cancelled"}))

    (print {event: "tournament-cancelled", tournament-id: tournament-id})
    (ok true)
  )
)

(define-private (update-player-elo (player1 principal) (player2 principal) (player1-won bool))
  (let (
    (stats1 (default-to {tournaments-played: u0, tournaments-won: u0, total-earnings: u0, win-rate: u0, current-elo: u1000}
                        (map-get? player-stats player1)))
    (stats2 (default-to {tournaments-played: u0, tournaments-won: u0, total-earnings: u0, win-rate: u0, current-elo: u1000}
                        (map-get? player-stats player2)))
  )
    (map-set player-stats player1
      (merge stats1 {current-elo: (if player1-won (+ (get current-elo stats1) u25) (- (get current-elo stats1) u15))}))

    (map-set player-stats player2
      (merge stats2 {current-elo: (if player1-won (- (get current-elo stats2) u15) (+ (get current-elo stats2) u25))}))
  )
)

(define-private (get-participant-count (tournament-id uint))
  u0
)

(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments tournament-id)
)

(define-read-only (get-match (match-id uint))
  (map-get? matches match-id)
)

(define-read-only (get-player-stats (player principal))
  (map-get? player-stats player)
)

(define-read-only (get-leaderboard-entry (game-type (string-ascii 64)) (player principal))
  (map-get? leaderboard-entries {game-type: game-type, player: player})
)

(define-read-only (get-platform-stats)
  (ok {
    total-prize-pool: (var-get total-prize-pool),
    total-tournaments: (- (var-get next-tournament-id) u1)
  })
)
