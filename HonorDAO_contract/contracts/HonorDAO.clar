;; title: HonorDAO
;; version: 1.0.0
;; summary: Achievement recognition protocol with merit-based voting
;; description: A decentralized protocol for recognizing and validating achievements through community-driven merit-based voting

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-vote (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-insufficient-reputation (err u107))
(define-constant err-achievement-not-verified (err u108))

;; Minimum reputation required to create achievements
(define-constant min-reputation-to-create u10)

;; Minimum votes required to verify an achievement
(define-constant min-votes-to-verify u3)

;; Voting duration in blocks (approximately 24 hours with 10-minute blocks)
(define-constant voting-duration u144)

;; data vars
(define-data-var achievement-nonce uint u0)
(define-data-var proposal-nonce uint u0)

;; data maps

;; User reputation scores
(define-map user-reputation principal uint)

;; Achievement records
(define-map achievements
    uint
    {
        creator: principal,
        recipient: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        category: (string-ascii 50),
        created-at: uint,
        verified: bool,
        votes-for: uint,
        votes-against: uint,
        voting-ends-at: uint
    }
)

;; Track votes on achievements
(define-map achievement-votes
    { achievement-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; User achievement collection
(define-map user-achievements
    { user: principal, achievement-id: uint }
    bool
)

;; Voting power (derived from reputation)
(define-map voting-power principal uint)

;; public functions

;; Initialize a user's reputation (can only be done once)
(define-public (initialize-user)
    (let ((caller tx-sender))
        (match (map-get? user-reputation caller)
            existing-rep (err err-already-exists)
            (begin
                (map-set user-reputation caller u5)
                (map-set voting-power caller u1)
                (ok true)
            )
        )
    )
)

;; Create a new achievement for a recipient
(define-public (create-achievement
    (recipient principal)
    (title (string-ascii 100))
    (description (string-utf8 500))
    (category (string-ascii 50)))
    (let
        (
            (creator tx-sender)
            (creator-rep (default-to u0 (map-get? user-reputation creator)))
            (achievement-id (var-get achievement-nonce))
            (current-height stacks-block-height)
        )
        ;; Check if creator has minimum reputation
        (asserts! (>= creator-rep min-reputation-to-create) err-insufficient-reputation)

        ;; Create the achievement
        (map-set achievements achievement-id {
            creator: creator,
            recipient: recipient,
            title: title,
            description: description,
            category: category,
            created-at: current-height,
            verified: false,
            votes-for: u0,
            votes-against: u0,
            voting-ends-at: (+ current-height voting-duration)
        })

        ;; Increment nonce
        (var-set achievement-nonce (+ achievement-id u1))

        (ok achievement-id)
    )
)

;; Vote on an achievement (merit-based voting)
(define-public (vote-on-achievement (achievement-id uint) (vote-for bool))
    (let
        (
            (voter tx-sender)
            (voter-rep (default-to u0 (map-get? user-reputation voter)))
            (voter-power (default-to u1 (map-get? voting-power voter)))
            (achievement-opt (map-get? achievements achievement-id))
        )
        ;; Check if achievement exists
        (asserts! (is-some achievement-opt) err-not-found)

        (let ((achievement (unwrap-panic achievement-opt)))
            ;; Check if voting is still open
            (asserts! (<= stacks-block-height (get voting-ends-at achievement)) err-voting-closed)

            ;; Check if already voted
            (asserts! (is-none (map-get? achievement-votes { achievement-id: achievement-id, voter: voter }))
                err-already-voted)

            ;; Require minimum reputation to vote
            (asserts! (>= voter-rep u1) err-insufficient-reputation)

            ;; Calculate vote weight based on reputation
            (let ((vote-weight (calculate-vote-weight voter-rep)))
                ;; Record the vote
                (map-set achievement-votes
                    { achievement-id: achievement-id, voter: voter }
                    { vote: vote-for, weight: vote-weight }
                )

                ;; Update achievement vote counts
                (if vote-for
                    (map-set achievements achievement-id
                        (merge achievement { votes-for: (+ (get votes-for achievement) vote-weight) }))
                    (map-set achievements achievement-id
                        (merge achievement { votes-against: (+ (get votes-against achievement) vote-weight) }))
                )

                ;; Check if achievement should be verified
                (let ((verification-result (check-and-verify-achievement achievement-id)))
                    (ok true)
                )
            )
        )
    )
)

;; Claim a verified achievement
(define-public (claim-achievement (achievement-id uint))
    (let
        (
            (claimer tx-sender)
            (achievement-opt (map-get? achievements achievement-id))
        )
        ;; Check if achievement exists
        (asserts! (is-some achievement-opt) err-not-found)

        (let ((achievement (unwrap-panic achievement-opt)))
            ;; Check if claimer is the recipient
            (asserts! (is-eq claimer (get recipient achievement)) err-unauthorized)

            ;; Check if achievement is verified
            (asserts! (get verified achievement) err-achievement-not-verified)

            ;; Add achievement to user's collection
            (map-set user-achievements
                { user: claimer, achievement-id: achievement-id }
                true
            )

            ;; Increase user reputation
            (let (
                (current-rep (default-to u0 (map-get? user-reputation claimer)))
                (dummy1 (map-set user-reputation claimer (+ current-rep u1)))
                (power-update1 (update-voting-power claimer (+ current-rep u1)))
            )
                true
            )

            ;; Reward the creator with reputation
            (let (
                (creator-rep (default-to u0 (map-get? user-reputation (get creator achievement))))
                (dummy2 (map-set user-reputation (get creator achievement) (+ creator-rep u2)))
                (power-update2 (update-voting-power (get creator achievement) (+ creator-rep u2)))
            )
                true
            )

            (ok true)
        )
    )
)

;; read only functions

;; Get achievement details
(define-read-only (get-achievement (achievement-id uint))
    (ok (map-get? achievements achievement-id))
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
    (ok (default-to u0 (map-get? user-reputation user)))
)

;; Get user voting power
(define-read-only (get-voting-power (user principal))
    (ok (default-to u1 (map-get? voting-power user)))
)

;; Check if user has claimed achievement
(define-read-only (has-achievement (user principal) (achievement-id uint))
    (ok (default-to false (map-get? user-achievements { user: user, achievement-id: achievement-id })))
)

;; Get vote on achievement
(define-read-only (get-vote (achievement-id uint) (voter principal))
    (ok (map-get? achievement-votes { achievement-id: achievement-id, voter: voter }))
)

;; Get current achievement nonce
(define-read-only (get-achievement-count)
    (ok (var-get achievement-nonce))
)

;; Check if achievement is verified
(define-read-only (is-achievement-verified (achievement-id uint))
    (match (map-get? achievements achievement-id)
        achievement (ok (get verified achievement))
        (ok false)
    )
)

;; private functions

;; Calculate vote weight based on reputation
(define-private (calculate-vote-weight (reputation uint))
    (if (<= reputation u10)
        u1
        (if (<= reputation u50)
            u2
            (if (<= reputation u100)
                u3
                u5
            )
        )
    )
)

;; Update voting power based on reputation
(define-private (update-voting-power (user principal) (reputation uint))
    (let ((power (calculate-vote-weight reputation)))
        (map-set voting-power user power)
        (ok true)
    )
)

;; Check if achievement should be verified and verify if conditions are met
(define-private (check-and-verify-achievement (achievement-id uint))
    (let ((achievement-opt (map-get? achievements achievement-id)))
        (match achievement-opt
            achievement
            (if (and
                    (not (get verified achievement))
                    (>= (get votes-for achievement) min-votes-to-verify)
                    (> (get votes-for achievement) (get votes-against achievement))
                )
                (begin
                    (map-set achievements achievement-id
                        (merge achievement { verified: true }))
                    (ok true)
                )
                (ok false)
            )
            (ok false)
        )
    )
)
