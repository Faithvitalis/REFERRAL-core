;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Referral Reward Engine
;; ---------------------------------------------------------------------------
;; - Users can register a referrer once
;; - Authorized app contracts trigger referral rewards
;; - Referrers accumulate STX rewards
;; - Referrers can claim rewards at any time
;;
;; Clarinet-friendly:
;; - No loops
;; - Small maps
;; - Deterministic logic
;; - Easy to test
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ==============================
;; ERRORS
;; ==============================

(define-constant err-not-authorized        (err u100))
(define-constant err-already-referred      (err u101))
(define-constant err-self-referral         (err u102))
(define-constant err-no-rewards             (err u103))
(define-constant err-invalid-reward         (err u104))

;; ==============================
;; CONSTANTS
;; Contract owner principal
(define-constant contract-owner 'SP000000000000000000002Q6VF78)
;; ==============================

;; Default reward paid per successful referral event (in microSTX)
(define-constant DEFAULT-REWARD u1000000) ;; 1 STX

;; ==============================
;; DATA STORAGE
;; ==============================

;; user => referrer
(define-map referrer-of
  { user: principal }
  { referrer: principal })

;; referrer => number of successful referrals
(define-map referral-count
  { referrer: principal }
  { count: uint })

;; referrer => accumulated rewards (microSTX)
(define-map rewards-earned
  { referrer: principal }
  { amount: uint })

;; authorized app contracts
(define-map authorized-callers
  { caller: principal }
  { allowed: bool })

;; ==============================
;; READ-ONLY FUNCTIONS
;; ==============================

(define-read-only (get-referrer (user principal))
  (map-get? referrer-of { user: user }))

(define-read-only (get-referral-count (referrer principal))
  (default-to u0
    (get count
      (map-get? referral-count { referrer: referrer })) ))

(define-read-only (get-rewards (referrer principal))
  (default-to u0
    (get amount
      (map-get? rewards-earned { referrer: referrer })) ))

(define-read-only (is-authorized (caller principal))
  (default-to false
    (get allowed
      (map-get? authorized-callers { caller: caller })) ))

;; ==============================
;; ADMIN FUNCTIONS
;; ==============================

;; Contract owner authorizes an app contract
(define-public (authorize-caller (caller principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-set authorized-callers
      { caller: caller }
      { allowed: true })
    (ok true)))

;; Contract owner revokes authorization
(define-public (revoke-caller (caller principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (map-delete authorized-callers { caller: caller })
    (ok true)))

;; ==============================
;; USER FUNCTIONS
;; ==============================

;; Register a referrer (can only be done once)
(define-public (register-referral (referrer principal))
  (begin
    ;; user can only register once
    (asserts!
      (is-none (map-get? referrer-of { user: tx-sender }))
      err-already-referred)

    ;; prevent self-referral
    (asserts!
      (not (is-eq referrer tx-sender))
      err-self-referral)

    (map-set referrer-of
      { user: tx-sender }
      { referrer: referrer })

    (ok true)))

;; ==============================
;; APP / PROTOCOL FUNCTIONS
;; ==============================

;; Called by authorized app contracts when a referral action occurs
(define-public (trigger-referral (user principal))
  (begin
    ;; only authorized callers
    (asserts!
      (is-authorized contract-caller)
      err-not-authorized)

    (match (map-get? referrer-of { user: user })
      ref-data
        (begin
          (let (
            (referrer (get referrer ref-data))
            (current-count
              (default-to u0
                (get count
                  (map-get? referral-count
                    { referrer: referrer }))))
            (current-rewards
              (default-to u0
                (get amount
                  (map-get? rewards-earned
                    { referrer: referrer }))))
            )

            ;; increment referral count
            (map-set referral-count
              { referrer: referrer }
              { count: (+ current-count u1) })

            ;; add reward
            (map-set rewards-earned
              { referrer: referrer }
              { amount: (+ current-rewards DEFAULT-REWARD) })

            (ok true)))
      ;; no referrer registered
      (ok false))))

;; ==============================
;; CLAIMING REWARDS
;; ==============================

(define-public (claim-rewards)
  (let (
    (earned
      (default-to u0
        (get amount
          (map-get? rewards-earned
            { referrer: tx-sender }))))
    )
    (asserts! (> earned u0) err-no-rewards)

    ;; reset rewards BEFORE transfer (reentrancy safe)
    (map-set rewards-earned
      { referrer: tx-sender }
      { amount: u0 })

    ;; transfer STX from contract to user
    (try!
      (stx-transfer? earned (as-contract tx-sender) tx-sender))

    (ok earned)))
