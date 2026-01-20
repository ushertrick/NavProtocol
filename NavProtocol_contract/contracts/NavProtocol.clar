;; title: NavProtocol
;; version: 1.0.0
;; summary: Self-piloting vehicle protocol for synthetic exposure to autonomous navigation systems
;; description: Delivers synthetic exposure to autonomous navigation systems proliferation,
;;              driverless infrastructure readiness, and mobility automation milestones.

;; ========================================
;; TRAITS
;; ========================================

;; ========================================
;; TOKEN DEFINITIONS
;; ========================================

;; NAV Token - Protocol governance and utility token
(define-fungible-token nav-token)

;; Synthetic Exposure Token - Represents exposure positions
(define-fungible-token synth-exposure)

;; ========================================
;; CONSTANTS
;; ========================================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-POSITION-NOT-FOUND (err u103))
(define-constant ERR-MILESTONE-NOT-FOUND (err u104))
(define-constant ERR-POSITION-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-MILESTONE (err u106))
(define-constant ERR-MILESTONE-NOT-ACTIVE (err u107))
(define-constant ERR-POSITION-LOCKED (err u108))
(define-constant ERR-INVALID-EXPOSURE-TYPE (err u109))
(define-constant ERR-OVERFLOW (err u110))

;; Protocol parameters
(define-constant PROTOCOL-FEE-BPS u50) ;; 0.5% fee in basis points
(define-constant MIN-POSITION-SIZE u1000000) ;; Minimum 1 NAV token (6 decimals)
(define-constant MAX-LEVERAGE u5) ;; Maximum 5x leverage
(define-constant LOCK-PERIOD u144) ;; ~24 hours in blocks

;; Exposure type identifiers
(define-constant EXPOSURE-AV-PROLIFERATION u1) ;; Autonomous Vehicle Proliferation
(define-constant EXPOSURE-INFRASTRUCTURE u2)   ;; Driverless Infrastructure Readiness
(define-constant EXPOSURE-AUTOMATION u3)       ;; Mobility Automation Milestones

;; ========================================
;; DATA VARIABLES
;; ========================================

;; Protocol state
(define-data-var protocol-paused bool false)
(define-data-var total-positions uint u0)
(define-data-var total-exposure-value uint u0)
(define-data-var milestone-count uint u0)
(define-data-var protocol-treasury uint u0)

;; Index values for each exposure type (scaled by 1e6)
(define-data-var av-proliferation-index uint u1000000)
(define-data-var infrastructure-index uint u1000000)
(define-data-var automation-index uint u1000000)

;; ========================================
;; DATA MAPS
;; ========================================

;; User positions tracking
(define-map positions
    { owner: principal, position-id: uint }
    {
        exposure-type: uint,
        collateral: uint,
        leverage: uint,
        entry-index: uint,
        created-at: uint,
        locked-until: uint,
        is-active: bool
    }
)

;; User position counter
(define-map user-position-count principal uint)

;; Milestones for autonomous navigation progress
(define-map milestones
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        target-date: uint,
        impact-factor: uint,  ;; Basis points impact on index
        exposure-type: uint,
        achieved: bool,
        achieved-at: uint
    }
)

;; User staking information
(define-map stakers
    principal
    {
        staked-amount: uint,
        stake-start: uint,
        rewards-claimed: uint
    }
)

;; Protocol administrators
(define-map administrators principal bool)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is administrator
(define-private (is-admin)
    (or (is-owner) (default-to false (map-get? administrators tx-sender)))
)

;; Calculate protocol fee
(define-private (calculate-fee (amount uint))
    (/ (* amount PROTOCOL-FEE-BPS) u10000)
)

;; Get current index for exposure type
(define-private (get-index-for-type (exposure-type uint))
    (if (is-eq exposure-type EXPOSURE-AV-PROLIFERATION)
        (var-get av-proliferation-index)
        (if (is-eq exposure-type EXPOSURE-INFRASTRUCTURE)
            (var-get infrastructure-index)
            (if (is-eq exposure-type EXPOSURE-AUTOMATION)
                (var-get automation-index)
                u0
            )
        )
    )
)

;; Update index for exposure type
(define-private (update-index-for-type (exposure-type uint) (new-value uint))
    (if (is-eq exposure-type EXPOSURE-AV-PROLIFERATION)
        (ok (var-set av-proliferation-index new-value))
        (if (is-eq exposure-type EXPOSURE-INFRASTRUCTURE)
            (ok (var-set infrastructure-index new-value))
            (if (is-eq exposure-type EXPOSURE-AUTOMATION)
                (ok (var-set automation-index new-value))
                ERR-INVALID-EXPOSURE-TYPE
            )
        )
    )
)

;; Validate exposure type
(define-private (is-valid-exposure-type (exposure-type uint))
    (or
        (is-eq exposure-type EXPOSURE-AV-PROLIFERATION)
        (or
            (is-eq exposure-type EXPOSURE-INFRASTRUCTURE)
            (is-eq exposure-type EXPOSURE-AUTOMATION)
        )
    )
)

;; ========================================
;; PUBLIC FUNCTIONS
;; ========================================

;; Initialize protocol with initial token supply
(define-public (initialize (initial-supply uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (try! (ft-mint? nav-token initial-supply CONTRACT-OWNER))
        (ok true)
    )
)

;; Add administrator
(define-public (add-administrator (admin principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set administrators admin true)
        (ok true)
    )
)

;; Remove administrator
(define-public (remove-administrator (admin principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-delete administrators admin)
        (ok true)
    )
)

;; Pause/unpause protocol
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Open a new synthetic exposure position
(define-public (open-position (exposure-type uint) (collateral uint) (leverage uint))
    (let
        (
            (user tx-sender)
            (user-positions (default-to u0 (map-get? user-position-count user)))
            (position-id (+ user-positions u1))
            (current-index (get-index-for-type exposure-type))
            (fee (calculate-fee collateral))
            (net-collateral (- collateral fee))
        )
        ;; Validations
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-exposure-type exposure-type) ERR-INVALID-EXPOSURE-TYPE)
        (asserts! (>= collateral MIN-POSITION-SIZE) ERR-INVALID-AMOUNT)
        (asserts! (and (>= leverage u1) (<= leverage MAX-LEVERAGE)) ERR-INVALID-AMOUNT)
        (asserts! (> current-index u0) ERR-INVALID-EXPOSURE-TYPE)

        ;; Transfer collateral from user
        (try! (ft-transfer? nav-token collateral user (as-contract tx-sender)))

        ;; Update treasury with fee
        (var-set protocol-treasury (+ (var-get protocol-treasury) fee))

        ;; Create position
        (map-set positions
            { owner: user, position-id: position-id }
            {
                exposure-type: exposure-type,
                collateral: net-collateral,
                leverage: leverage,
                entry-index: current-index,
                created-at: stacks-block-height,
                locked-until: (+ stacks-block-height LOCK-PERIOD),
                is-active: true
            }
        )

        ;; Update counters
        (map-set user-position-count user position-id)
        (var-set total-positions (+ (var-get total-positions) u1))
        (var-set total-exposure-value (+ (var-get total-exposure-value) (* net-collateral leverage)))

        ;; Mint synthetic exposure tokens
        (try! (ft-mint? synth-exposure (* net-collateral leverage) user))

        (ok position-id)
    )
)

;; Close an existing position
(define-public (close-position (position-id uint))
    (let
        (
            (user tx-sender)
            (position (unwrap! (map-get? positions { owner: user, position-id: position-id }) ERR-POSITION-NOT-FOUND))
            (current-index (get-index-for-type (get exposure-type position)))
            (entry-index (get entry-index position))
            (collateral (get collateral position))
            (leverage (get leverage position))
            (exposure-amount (* collateral leverage))
            ;; Calculate PnL based on index movement
            (index-change (- current-index entry-index))
            (pnl-raw (/ (* exposure-amount index-change) entry-index))
            (payout (if (> current-index entry-index)
                        (+ collateral pnl-raw)
                        (if (> collateral pnl-raw)
                            (- collateral pnl-raw)
                            u0)))
            (fee (calculate-fee payout))
            (net-payout (- payout fee))
        )
        ;; Validations
        (asserts! (get is-active position) ERR-POSITION-NOT-FOUND)
        (asserts! (>= stacks-block-height (get locked-until position)) ERR-POSITION-LOCKED)

        ;; Burn synthetic exposure tokens
        (try! (ft-burn? synth-exposure exposure-amount user))

        ;; Transfer payout to user
        (if (> net-payout u0)
            (try! (as-contract (ft-transfer? nav-token net-payout tx-sender user)))
            true
        )

        ;; Update treasury with fee
        (var-set protocol-treasury (+ (var-get protocol-treasury) fee))

        ;; Mark position as closed
        (map-set positions
            { owner: user, position-id: position-id }
            (merge position { is-active: false })
        )

        ;; Update counters
        (var-set total-positions (- (var-get total-positions) u1))
        (var-set total-exposure-value (- (var-get total-exposure-value) exposure-amount))

        (ok net-payout)
    )
)

;; Stake NAV tokens
(define-public (stake (amount uint))
    (let
        (
            (user tx-sender)
            (current-stake (default-to
                { staked-amount: u0, stake-start: u0, rewards-claimed: u0 }
                (map-get? stakers user)))
        )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer tokens to contract
        (try! (ft-transfer? nav-token amount user (as-contract tx-sender)))

        ;; Update staking record
        (map-set stakers user {
            staked-amount: (+ (get staked-amount current-stake) amount),
            stake-start: (if (is-eq (get staked-amount current-stake) u0)
                            stacks-block-height
                            (get stake-start current-stake)),
            rewards-claimed: (get rewards-claimed current-stake)
        })

        (ok true)
    )
)

;; Unstake NAV tokens
(define-public (unstake (amount uint))
    (let
        (
            (user tx-sender)
            (stake-info (unwrap! (map-get? stakers user) ERR-INSUFFICIENT-BALANCE))
        )
        (asserts! (>= (get staked-amount stake-info) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer tokens back to user
        (try! (as-contract (ft-transfer? nav-token amount tx-sender user)))

        ;; Update staking record
        (map-set stakers user {
            staked-amount: (- (get staked-amount stake-info) amount),
            stake-start: (get stake-start stake-info),
            rewards-claimed: (get rewards-claimed stake-info)
        })

        (ok true)
    )
)

;; Add a new milestone
(define-public (add-milestone
    (name (string-ascii 64))
    (description (string-ascii 256))
    (target-date uint)
    (impact-factor uint)
    (exposure-type uint))
    (let
        (
            (milestone-id (+ (var-get milestone-count) u1))
        )
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-exposure-type exposure-type) ERR-INVALID-EXPOSURE-TYPE)

        (map-set milestones milestone-id {
            name: name,
            description: description,
            target-date: target-date,
            impact-factor: impact-factor,
            exposure-type: exposure-type,
            achieved: false,
            achieved-at: u0
        })

        (var-set milestone-count milestone-id)
        (ok milestone-id)
    )
)

;; Mark milestone as achieved and update relevant index
(define-public (achieve-milestone (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) ERR-MILESTONE-NOT-FOUND))
            (current-index (get-index-for-type (get exposure-type milestone)))
            (impact (get impact-factor milestone))
            (new-index (+ current-index (/ (* current-index impact) u10000)))
        )
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (not (get achieved milestone)) ERR-INVALID-MILESTONE)

        ;; Update milestone
        (map-set milestones milestone-id
            (merge milestone {
                achieved: true,
                achieved-at: stacks-block-height
            })
        )

        ;; Update the relevant index
        (try! (update-index-for-type (get exposure-type milestone) new-index))

        (ok new-index)
    )
)

;; Update index manually (for oracle integration)
(define-public (update-index (exposure-type uint) (new-value uint))
    (begin
        (asserts! (is-admin) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-exposure-type exposure-type) ERR-INVALID-EXPOSURE-TYPE)
        (asserts! (> new-value u0) ERR-INVALID-AMOUNT)
        (try! (update-index-for-type exposure-type new-value))
        (ok true)
    )
)

;; Withdraw protocol fees (owner only)
(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get protocol-treasury)) ERR-INSUFFICIENT-BALANCE)

        (try! (as-contract (ft-transfer? nav-token amount tx-sender recipient)))
        (var-set protocol-treasury (- (var-get protocol-treasury) amount))
        (ok true)
    )
)

;; Transfer NAV tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (try! (ft-transfer? nav-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get NAV token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance nav-token account))
)

;; Get synthetic exposure balance
(define-read-only (get-exposure-balance (account principal))
    (ok (ft-get-balance synth-exposure account))
)

;; Get position details
(define-read-only (get-position (owner principal) (position-id uint))
    (map-get? positions { owner: owner, position-id: position-id })
)

;; Get user's position count
(define-read-only (get-user-position-count (user principal))
    (default-to u0 (map-get? user-position-count user))
)

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
    (map-get? milestones milestone-id)
)

;; Get staking info
(define-read-only (get-stake-info (user principal))
    (map-get? stakers user)
)

;; Get current indices
(define-read-only (get-all-indices)
    {
        av-proliferation: (var-get av-proliferation-index),
        infrastructure: (var-get infrastructure-index),
        automation: (var-get automation-index)
    }
)

;; Get specific index
(define-read-only (get-index (exposure-type uint))
    (ok (get-index-for-type exposure-type))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    {
        total-positions: (var-get total-positions),
        total-exposure-value: (var-get total-exposure-value),
        milestone-count: (var-get milestone-count),
        treasury: (var-get protocol-treasury),
        paused: (var-get protocol-paused)
    }
)

;; Get position PnL
(define-read-only (get-position-pnl (owner principal) (position-id uint))
    (match (map-get? positions { owner: owner, position-id: position-id })
        position
        (let
            (
                (current-index (get-index-for-type (get exposure-type position)))
                (entry-index (get entry-index position))
                (collateral (get collateral position))
                (leverage (get leverage position))
                (exposure-amount (* collateral leverage))
            )
            (if (get is-active position)
                (ok {
                    current-value: (/ (* exposure-amount current-index) entry-index),
                    entry-value: exposure-amount,
                    pnl-percentage: (/ (* (- current-index entry-index) u10000) entry-index),
                    is-profit: (> current-index entry-index)
                })
                (ok {
                    current-value: u0,
                    entry-value: u0,
                    pnl-percentage: u0,
                    is-profit: false
                })
            )
        )
        ERR-POSITION-NOT-FOUND
    )
)

;; Check if protocol is paused
(define-read-only (is-paused)
    (var-get protocol-paused)
)

;; Get token name
(define-read-only (get-name)
    (ok "NavProtocol Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "NAV")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply nav-token))
)

;; Get token URI
(define-read-only (get-token-uri)
    (ok (some u"https://navprotocol.io/token-metadata.json"))
)

;; Check if address is admin
(define-read-only (is-administrator (address principal))
    (or (is-eq address CONTRACT-OWNER) (default-to false (map-get? administrators address)))
)
