;; Farm Equipment Rental Smart Contract
;; A comprehensive smart contract for managing farm equipment rentals

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u101))
(define-constant ERR_EQUIPMENT_NOT_AVAILABLE (err u102))
(define-constant ERR_RENTAL_NOT_FOUND (err u103))
(define-constant ERR_RENTAL_ALREADY_ACTIVE (err u104))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u105))
(define-constant ERR_RENTAL_NOT_ACTIVE (err u106))
(define-constant ERR_RENTAL_OVERDUE (err u107))
(define-constant ERR_INVALID_DURATION (err u108))
(define-constant ERR_EQUIPMENT_IN_USE (err u109))
(define-constant ERR_INVALID_DEPOSIT (err u110))
(define-constant ERR_DISPUTE_ALREADY_EXISTS (err u111))
(define-constant ERR_NOT_RENTER_OR_OWNER (err u112))
(define-constant ERR_INVALID_RATING (err u113))
(define-constant ERR_EQUIPMENT_ALREADY_EXISTS (err u114))
(define-constant ERR_INVALID_INPUT (err u115))

;; Equipment status constants
(define-constant STATUS_AVAILABLE u0)
(define-constant STATUS_RENTED u1)
(define-constant STATUS_MAINTENANCE u2)
(define-constant STATUS_RETIRED u3)

;; Rental status constants
(define-constant RENTAL_ACTIVE u0)
(define-constant RENTAL_COMPLETED u1)
(define-constant RENTAL_OVERDUE u2)
(define-constant RENTAL_CANCELLED u3)

;; Data structures
(define-map equipment
    { equipment-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        daily-rate: uint,
        deposit-required: uint,
        status: uint,
        location: (string-ascii 200),
        rating: uint,
        total-rentals: uint,
        created-at: uint
    }
)

(define-map rentals
    { rental-id: uint }
    {
        equipment-id: uint,
        renter: principal,
        owner: principal,
        start-date: uint,
        end-date: uint,
        daily-rate: uint,
        total-cost: uint,
        deposit: uint,
        status: uint,
        created-at: uint,
        returned-at: (optional uint)
    }
)

(define-map user-profiles
    { user: principal }
    {
        reputation-score: uint,
        total-rentals: uint,
        successful-rentals: uint,
        created-at: uint,
        is-verified: bool
    }
)

(define-map equipment-reviews
    { equipment-id: uint, renter: principal }
    {
        rating: uint,
        comment: (string-ascii 500),
        created-at: uint
    }
)

(define-map disputes
    { dispute-id: uint }
    {
        rental-id: uint,
        complainant: principal,
        respondent: principal,
        reason: (string-ascii 500),
        status: uint,
        created-at: uint,
        resolved-at: (optional uint)
    }
)

;; Data variables
(define-data-var next-equipment-id uint u1)
(define-data-var next-rental-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var platform-fee-rate uint u5) ;; 5% platform fee
(define-data-var minimum-rental-days uint u1)
(define-data-var maximum-rental-days uint u365)

;; Private helper functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (calculate-total-cost (daily-rate uint) (days uint))
    (* daily-rate days)
)

(define-private (calculate-platform-fee (total-cost uint))
    (/ (* total-cost (var-get platform-fee-rate)) u100)
)

(define-private (is-valid-duration (days uint))
    (and 
        (>= days (var-get minimum-rental-days))
        (<= days (var-get maximum-rental-days))
    )
)

(define-private (min-uint (a uint) (b uint))
    (if (<= a b) a b)
)

(define-private (max-uint (a uint) (b uint))
    (if (>= a b) a b)
)

(define-private (update-user-reputation (user principal) (successful bool))
    (let ((profile (default-to 
                    { reputation-score: u100, total-rentals: u0, successful-rentals: u0, created-at: stacks-block-height, is-verified: false }
                    (map-get? user-profiles { user: user }))))
        (map-set user-profiles
            { user: user }
            (merge profile {
                total-rentals: (+ (get total-rentals profile) u1),
                successful-rentals: (if successful 
                    (+ (get successful-rentals profile) u1) 
                    (get successful-rentals profile)),
                reputation-score: (if successful 
                    (min-uint u1000 (+ (get reputation-score profile) u10))
                    (max-uint u0 (- (get reputation-score profile) u5)))
            })
        )
    )
)

;; Input validation functions
(define-private (is-valid-string (input (string-ascii 500)))
    (> (len input) u0)
)

(define-private (is-valid-equipment-id (equipment-id uint))
    (and (> equipment-id u0) (< equipment-id (var-get next-equipment-id)))
)

(define-private (is-valid-rental-id (rental-id uint))
    (and (> rental-id u0) (< rental-id (var-get next-rental-id)))
)

(define-private (is-valid-dispute-id (dispute-id uint))
    (and (> dispute-id u0) (< dispute-id (var-get next-dispute-id)))
)

(define-private (is-valid-status (status uint))
    (<= status STATUS_RETIRED)
)

(define-private (is-valid-rating (rating uint))
    (and (>= rating u1) (<= rating u5))
)

(define-private (is-valid-rate (rate uint))
    (and (> rate u0) (< rate u1000000000)) ;; Reasonable upper limit
)

(define-private (is-valid-principal (user principal))
    ;; Basic validation - ensure principal is not null and not contract address
    (and (not (is-eq user (as-contract tx-sender))) 
         (not (is-eq user 'SP000000000000000000002Q6VF78))) ;; Standard null principal
)

(define-private (sanitize-name (input (string-ascii 100)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

(define-private (sanitize-description (input (string-ascii 500)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

(define-private (sanitize-category (input (string-ascii 50)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

(define-private (sanitize-location (input (string-ascii 200)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

(define-private (sanitize-comment (input (string-ascii 500)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

(define-private (sanitize-reason (input (string-ascii 500)))
    ;; Basic sanitization - ensure non-empty string
    (if (> (len input) u0) input "")
)

;; Public functions - Equipment Management
(define-public (register-equipment (name (string-ascii 100)) (description (string-ascii 500)) 
                                  (category (string-ascii 50)) (daily-rate uint) 
                                  (deposit-required uint) (location (string-ascii 200)))
    (let ((equipment-id (var-get next-equipment-id))
          (sanitized-name (sanitize-name name))
          (sanitized-description (sanitize-description description))
          (sanitized-category (sanitize-category category))
          (sanitized-location (sanitize-location location)))
        
        ;; Input validation
        (asserts! (is-valid-string name) ERR_INVALID_INPUT)
        (asserts! (is-valid-string description) ERR_INVALID_INPUT)
        (asserts! (is-valid-string category) ERR_INVALID_INPUT)
        (asserts! (is-valid-string location) ERR_INVALID_INPUT)
        (asserts! (is-valid-rate daily-rate) ERR_INVALID_DEPOSIT)
        (asserts! (is-valid-rate deposit-required) ERR_INVALID_DEPOSIT)
        (asserts! (is-none (map-get? equipment { equipment-id: equipment-id })) ERR_EQUIPMENT_ALREADY_EXISTS)
        
        (map-set equipment
            { equipment-id: equipment-id }
            {
                owner: tx-sender,
                name: sanitized-name,
                description: sanitized-description,
                category: sanitized-category,
                daily-rate: daily-rate,
                deposit-required: deposit-required,
                status: STATUS_AVAILABLE,
                location: sanitized-location,
                rating: u0,
                total-rentals: u0,
                created-at: stacks-block-height
            }
        )
        
        (var-set next-equipment-id (+ equipment-id u1))
        (ok equipment-id)
    )
)

(define-public (update-equipment-status (equipment-id uint) (new-status uint))
    (let ((equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND)))
        ;; Input validation
        (asserts! (is-valid-equipment-id equipment-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-status new-status) ERR_INVALID_INPUT)
        (asserts! (is-eq (get owner equipment-data) tx-sender) ERR_UNAUTHORIZED)
        
        (map-set equipment
            { equipment-id: equipment-id }
            (merge equipment-data { status: new-status })
        )
        (ok true)
    )
)

(define-public (update-equipment-rates (equipment-id uint) (new-daily-rate uint) (new-deposit uint))
    (let ((equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND)))
        ;; Input validation
        (asserts! (is-valid-equipment-id equipment-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-rate new-daily-rate) ERR_INVALID_DEPOSIT)
        (asserts! (is-valid-rate new-deposit) ERR_INVALID_DEPOSIT)
        (asserts! (is-eq (get owner equipment-data) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status equipment-data) STATUS_AVAILABLE) ERR_EQUIPMENT_IN_USE)
        
        (map-set equipment
            { equipment-id: equipment-id }
            (merge equipment-data { 
                daily-rate: new-daily-rate,
                deposit-required: new-deposit
            })
        )
        (ok true)
    )
)

;; Public functions - Rental Management
(define-public (create-rental (equipment-id uint) (rental-days uint))
    (let ((equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
          (rental-id (var-get next-rental-id))
          (total-cost (calculate-total-cost (get daily-rate equipment-data) rental-days))
          (platform-fee (calculate-platform-fee total-cost))
          (owner-payment (- total-cost platform-fee)))
        
        ;; Input validation
        (asserts! (is-valid-equipment-id equipment-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-duration rental-days) ERR_INVALID_DURATION)
        (asserts! (is-eq (get status equipment-data) STATUS_AVAILABLE) ERR_EQUIPMENT_NOT_AVAILABLE)
        (asserts! (not (is-eq tx-sender (get owner equipment-data))) ERR_UNAUTHORIZED)
        
        ;; Transfer deposit and rental payment
        (try! (stx-transfer? (get deposit-required equipment-data) tx-sender (as-contract tx-sender)))
        (try! (stx-transfer? total-cost tx-sender (get owner equipment-data)))
        
        ;; Update equipment status
        (map-set equipment
            { equipment-id: equipment-id }
            (merge equipment-data { 
                status: STATUS_RENTED,
                total-rentals: (+ (get total-rentals equipment-data) u1)
            })
        )
        
        ;; Create rental record
        (map-set rentals
            { rental-id: rental-id }
            {
                equipment-id: equipment-id,
                renter: tx-sender,
                owner: (get owner equipment-data),
                start-date: stacks-block-height,
                end-date: (+ stacks-block-height (* rental-days u144)), ;; Assuming 144 blocks per day
                daily-rate: (get daily-rate equipment-data),
                total-cost: total-cost,
                deposit: (get deposit-required equipment-data),
                status: RENTAL_ACTIVE,
                created-at: stacks-block-height,
                returned-at: none
            }
        )
        
        (var-set next-rental-id (+ rental-id u1))
        (ok rental-id)
    )
)

(define-public (return-equipment (rental-id uint))
    (let ((rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
          (equipment-data (unwrap! (map-get? equipment { equipment-id: (get equipment-id rental-data) }) ERR_EQUIPMENT_NOT_FOUND)))
        
        ;; Input validation
        (asserts! (is-valid-rental-id rental-id) ERR_INVALID_INPUT)
        (asserts! (is-eq (get renter rental-data) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status rental-data) RENTAL_ACTIVE) ERR_RENTAL_NOT_ACTIVE)
        
        ;; Return deposit to renter
        (try! (as-contract (stx-transfer? (get deposit rental-data) tx-sender (get renter rental-data))))
        
        ;; Update rental status
        (map-set rentals
            { rental-id: rental-id }
            (merge rental-data { 
                status: RENTAL_COMPLETED,
                returned-at: (some stacks-block-height)
            })
        )
        
        ;; Update equipment status
        (map-set equipment
            { equipment-id: (get equipment-id rental-data) }
            (merge equipment-data { status: STATUS_AVAILABLE })
        )
        
        ;; Update user reputation
        (update-user-reputation tx-sender true)
        (update-user-reputation (get owner rental-data) true)
        
        (ok true)
    )
)

(define-public (extend-rental (rental-id uint) (additional-days uint))
    (let ((rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
          (additional-cost (calculate-total-cost (get daily-rate rental-data) additional-days)))
        
        ;; Input validation
        (asserts! (is-valid-rental-id rental-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-duration additional-days) ERR_INVALID_DURATION)
        (asserts! (is-eq (get renter rental-data) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status rental-data) RENTAL_ACTIVE) ERR_RENTAL_NOT_ACTIVE)
        
        ;; Transfer additional payment
        (try! (stx-transfer? additional-cost tx-sender (get owner rental-data)))
        
        ;; Update rental
        (map-set rentals
            { rental-id: rental-id }
            (merge rental-data { 
                end-date: (+ (get end-date rental-data) (* additional-days u144)),
                total-cost: (+ (get total-cost rental-data) additional-cost)
            })
        )
        
        (ok true)
    )
)

;; Public functions - Review System
(define-public (submit-review (equipment-id uint) (rating uint) (comment (string-ascii 500)))
    (let ((equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) ERR_EQUIPMENT_NOT_FOUND))
          (sanitized-comment (sanitize-comment comment)))
        
        ;; Input validation
        (asserts! (is-valid-equipment-id equipment-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-rating rating) ERR_INVALID_RATING)
        (asserts! (is-valid-string comment) ERR_INVALID_INPUT)
        
        (map-set equipment-reviews
            { equipment-id: equipment-id, renter: tx-sender }
            {
                rating: rating,
                comment: sanitized-comment,
                created-at: stacks-block-height
            }
        )
        
        ;; Update equipment average rating (simplified calculation)
        (let ((current-rating (get rating equipment-data))
              (total-rentals (get total-rentals equipment-data))
              (new-average (if (is-eq total-rentals u0) 
                           rating 
                           (/ (+ (* current-rating total-rentals) rating) (+ total-rentals u1)))))
            (map-set equipment
                { equipment-id: equipment-id }
                (merge equipment-data { rating: new-average })
            )
        )
        
        (ok true)
    )
)

;; Public functions - Dispute Management
(define-public (create-dispute (rental-id uint) (reason (string-ascii 500)))
    (let ((rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND))
          (dispute-id (var-get next-dispute-id))
          (sanitized-reason (sanitize-reason reason)))
        
        ;; Input validation
        (asserts! (is-valid-rental-id rental-id) ERR_INVALID_INPUT)
        (asserts! (is-valid-string reason) ERR_INVALID_INPUT)
        (asserts! (or (is-eq tx-sender (get renter rental-data)) (is-eq tx-sender (get owner rental-data))) ERR_NOT_RENTER_OR_OWNER)
        (asserts! (is-none (map-get? disputes { dispute-id: dispute-id })) ERR_DISPUTE_ALREADY_EXISTS)
        
        (map-set disputes
            { dispute-id: dispute-id }
            {
                rental-id: rental-id,
                complainant: tx-sender,
                respondent: (if (is-eq tx-sender (get renter rental-data)) (get owner rental-data) (get renter rental-data)),
                reason: sanitized-reason,
                status: u0,
                created-at: stacks-block-height,
                resolved-at: none
            }
        )
        
        (var-set next-dispute-id (+ dispute-id u1))
        (ok dispute-id)
    )
)

;; Admin functions
(define-public (resolve-dispute (dispute-id uint) (favor-complainant bool))
    (let ((dispute-data (unwrap! (map-get? disputes { dispute-id: dispute-id }) ERR_RENTAL_NOT_FOUND)))
        
        ;; Input validation
        (asserts! (is-valid-dispute-id dispute-id) ERR_INVALID_INPUT)
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        
        (map-set disputes
            { dispute-id: dispute-id }
            (merge dispute-data { 
                status: (if favor-complainant u1 u2),
                resolved-at: (some stacks-block-height)
            })
        )
        
        (ok true)
    )
)

(define-public (set-platform-fee-rate (new-rate uint))
    (begin
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (<= new-rate u20) ERR_UNAUTHORIZED) ;; Max 20% fee
        (var-set platform-fee-rate new-rate)
        (ok true)
    )
)

(define-public (verify-user (user principal))
    (let ((profile (default-to 
                    { reputation-score: u100, total-rentals: u0, successful-rentals: u0, created-at: stacks-block-height, is-verified: false }
                    (map-get? user-profiles { user: user }))))
        ;; Input validation
        (asserts! (is-valid-principal user) ERR_INVALID_INPUT)
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        
        (map-set user-profiles
            { user: user }
            (merge profile { is-verified: true })
        )
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-equipment (equipment-id uint))
    (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-rental (rental-id uint))
    (map-get? rentals { rental-id: rental-id })
)

(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles { user: user })
)

(define-read-only (get-equipment-review (equipment-id uint) (renter principal))
    (map-get? equipment-reviews { equipment-id: equipment-id, renter: renter })
)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-platform-fee-rate)
    (var-get platform-fee-rate)
)

(define-read-only (get-contract-stats)
    {
        total-equipment: (var-get next-equipment-id),
        total-rentals: (var-get next-rental-id),
        total-disputes: (var-get next-dispute-id),
        platform-fee-rate: (var-get platform-fee-rate)
    }
)

;; Emergency functions
(define-public (emergency-pause-rental (rental-id uint))
    (let ((rental-data (unwrap! (map-get? rentals { rental-id: rental-id }) ERR_RENTAL_NOT_FOUND)))
        ;; Input validation
        (asserts! (is-valid-rental-id rental-id) ERR_INVALID_INPUT)
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        
        (map-set rentals
            { rental-id: rental-id }
            (merge rental-data { status: RENTAL_CANCELLED })
        )
        
        ;; Refund deposit
        (try! (as-contract (stx-transfer? (get deposit rental-data) tx-sender (get renter rental-data))))
        
        (ok true)
    )
)