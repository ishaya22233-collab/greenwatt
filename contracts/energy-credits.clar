;; title: Energy Credits Contract
;; version: 1.0.0
;; summary: Manages renewable energy credits (RECs) for solar and wind power production
;; description: Comprehensive smart contract for minting, managing, and tracking renewable energy credits

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_CREDIT_NOT_FOUND (err u404))
(define-constant ERR_INVALID_PRODUCER (err u403))
(define-constant ERR_INSUFFICIENT_CREDITS (err u402))
(define-constant ERR_INVALID_ENERGY_DATA (err u400))
(define-constant ERR_PRODUCER_NOT_REGISTERED (err u405))
(define-constant ERR_CREDIT_ALREADY_RETIRED (err u406))
(define-constant ERR_INVALID_VERIFICATION (err u407))

;; data vars
(define-data-var credit-counter uint u0)
(define-data-var total-credits-minted uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var contract-admin principal CONTRACT_OWNER)

;; data maps
(define-map energy-producers
    { producer-id: principal }
    {
        registered-date: uint,
        producer-name: (string-ascii 100),
        energy-type: (string-ascii 20),
        capacity-mw: uint,
        location: (string-ascii 100),
        is-verified: bool,
        total-production: uint,
        total-credits-minted: uint
    }
)

(define-map energy-credits
    { credit-id: uint }
    {
        producer-id: principal,
        owner: principal,
        energy-type: (string-ascii 20),
        energy-amount-mwh: uint,
        production-date: uint,
        mint-date: uint,
        verification-hash: (string-ascii 64),
        is-retired: bool,
        retirement-date: (optional uint),
        location: (string-ascii 100)
    }
)

(define-map user-credits
    { owner: principal }
    {
        total-credits: uint,
        solar-credits: uint,
        wind-credits: uint,
        retired-credits: uint
    }
)

(define-map production-records
    { producer-id: principal, record-id: uint }
    {
        production-date: uint,
        energy-amount-mwh: uint,
        energy-type: (string-ascii 20),
        verification-hash: (string-ascii 64),
        credits-minted: uint,
        is-verified: bool
    }
)

(define-map credit-transfers
    { credit-id: uint, transfer-id: uint }
    {
        from-owner: principal,
        to-owner: principal,
        transfer-date: uint,
        transfer-price: (optional uint)
    }
)

;; public functions
(define-public (register-producer
    (producer-name (string-ascii 100))
    (energy-type (string-ascii 20))
    (capacity-mw uint)
    (location (string-ascii 100)))
    
    (let ((producer-id tx-sender))
        ;; Validate input data
        (asserts! (> (len producer-name) u0) ERR_INVALID_ENERGY_DATA)
        (asserts! (> capacity-mw u0) ERR_INVALID_ENERGY_DATA)
        (asserts! (or (is-eq energy-type "solar") (is-eq energy-type "wind")) ERR_INVALID_ENERGY_DATA)
        
        ;; Register the producer
        (map-set energy-producers
            { producer-id: producer-id }
            {
                registered-date: stacks-block-height,
                producer-name: producer-name,
                energy-type: energy-type,
                capacity-mw: capacity-mw,
                location: location,
                is-verified: false,
                total-production: u0,
                total-credits-minted: u0
            }
        )
        
        (ok producer-id)
    )
)

(define-public (verify-producer (producer-id principal))
    (let ((producer-data (unwrap! (map-get? energy-producers { producer-id: producer-id }) ERR_INVALID_PRODUCER)))
        ;; Only admin can verify producers
        (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
        
        ;; Update producer verification status
        (map-set energy-producers
            { producer-id: producer-id }
            (merge producer-data { is-verified: true })
        )
        
        (ok true)
    )
)

(define-public (mint-credits
    (energy-amount-mwh uint)
    (production-date uint)
    (verification-hash (string-ascii 64)))
    
    (let ((producer-data (unwrap! (map-get? energy-producers { producer-id: tx-sender }) ERR_PRODUCER_NOT_REGISTERED))
          (new-credit-id (+ (var-get credit-counter) u1))
          (record-id (+ (get total-credits-minted producer-data) u1)))
        
        ;; Validate producer is verified
        (asserts! (get is-verified producer-data) ERR_INVALID_VERIFICATION)
        
        ;; Validate input data
        (asserts! (> energy-amount-mwh u0) ERR_INVALID_ENERGY_DATA)
        (asserts! (> (len verification-hash) u0) ERR_INVALID_ENERGY_DATA)
        
        ;; Create the credit
        (map-set energy-credits
            { credit-id: new-credit-id }
            {
                producer-id: tx-sender,
                owner: tx-sender,
                energy-type: (get energy-type producer-data),
                energy-amount-mwh: energy-amount-mwh,
                production-date: production-date,
                mint-date: stacks-block-height,
                verification-hash: verification-hash,
                is-retired: false,
                retirement-date: none,
                location: (get location producer-data)
            }
        )
        
        ;; Record production data
        (map-set production-records
            { producer-id: tx-sender, record-id: record-id }
            {
                production-date: production-date,
                energy-amount-mwh: energy-amount-mwh,
                energy-type: (get energy-type producer-data),
                verification-hash: verification-hash,
                credits-minted: new-credit-id,
                is-verified: true
            }
        )
        
        ;; Update producer stats
        (map-set energy-producers
            { producer-id: tx-sender }
            (merge producer-data {
                total-production: (+ (get total-production producer-data) energy-amount-mwh),
                total-credits-minted: (+ (get total-credits-minted producer-data) u1)
            })
        )
        
        ;; Update user credits
        (let ((user-data (default-to {
            total-credits: u0,
            solar-credits: u0,
            wind-credits: u0,
            retired-credits: u0
        } (map-get? user-credits { owner: tx-sender }))))
            (map-set user-credits
                { owner: tx-sender }
                {
                    total-credits: (+ (get total-credits user-data) u1),
                    solar-credits: (if (is-eq (get energy-type producer-data) "solar")
                        (+ (get solar-credits user-data) u1)
                        (get solar-credits user-data)),
                    wind-credits: (if (is-eq (get energy-type producer-data) "wind")
                        (+ (get wind-credits user-data) u1)
                        (get wind-credits user-data)),
                    retired-credits: (get retired-credits user-data)
                }
            )
        )
        
        ;; Update global counters
        (var-set credit-counter new-credit-id)
        (var-set total-credits-minted (+ (var-get total-credits-minted) u1))
        
        (ok new-credit-id)
    )
)

(define-public (transfer-credit (credit-id uint) (new-owner principal))
    (let ((credit-data (unwrap! (map-get? energy-credits { credit-id: credit-id }) ERR_CREDIT_NOT_FOUND))
          (transfer-id (get-next-transfer-id credit-id)))
        
        ;; Only current owner can transfer
        (asserts! (is-eq tx-sender (get owner credit-data)) ERR_UNAUTHORIZED)
        
        ;; Credit must not be retired
        (asserts! (not (get is-retired credit-data)) ERR_CREDIT_ALREADY_RETIRED)
        
        ;; Update credit ownership
        (map-set energy-credits
            { credit-id: credit-id }
            (merge credit-data { owner: new-owner })
        )
        
        ;; Record the transfer
        (map-set credit-transfers
            { credit-id: credit-id, transfer-id: transfer-id }
            {
                from-owner: tx-sender,
                to-owner: new-owner,
                transfer-date: stacks-block-height,
                transfer-price: none
            }
        )
        
        ;; Update user credit balances
        (update-user-credit-balance tx-sender credit-data false)
        (update-user-credit-balance new-owner credit-data true)
        
        (ok true)
    )
)

(define-public (retire-credit (credit-id uint))
    (let ((credit-data (unwrap! (map-get? energy-credits { credit-id: credit-id }) ERR_CREDIT_NOT_FOUND)))
        
        ;; Only current owner can retire
        (asserts! (is-eq tx-sender (get owner credit-data)) ERR_UNAUTHORIZED)
        
        ;; Credit must not already be retired
        (asserts! (not (get is-retired credit-data)) ERR_CREDIT_ALREADY_RETIRED)
        
        ;; Update credit status
        (map-set energy-credits
            { credit-id: credit-id }
            (merge credit-data {
                is-retired: true,
                retirement-date: (some stacks-block-height)
            })
        )
        
        ;; Update user retired credits count
        (let ((user-data (default-to {
            total-credits: u0,
            solar-credits: u0,
            wind-credits: u0,
            retired-credits: u0
        } (map-get? user-credits { owner: tx-sender }))))
            (map-set user-credits
                { owner: tx-sender }
                (merge user-data {
                    retired-credits: (+ (get retired-credits user-data) u1)
                })
            )
        )
        
        ;; Update global retired count
        (var-set total-credits-retired (+ (var-get total-credits-retired) u1))
        
        (ok true)
    )
)

;; read only functions
(define-read-only (get-producer-info (producer-id principal))
    (map-get? energy-producers { producer-id: producer-id })
)

(define-read-only (get-credit-info (credit-id uint))
    (map-get? energy-credits { credit-id: credit-id })
)

(define-read-only (get-user-credits (owner principal))
    (map-get? user-credits { owner: owner })
)

(define-read-only (get-production-record (producer-id principal) (record-id uint))
    (map-get? production-records { producer-id: producer-id, record-id: record-id })
)

(define-read-only (get-credit-transfer (credit-id uint) (transfer-id uint))
    (map-get? credit-transfers { credit-id: credit-id, transfer-id: transfer-id })
)

(define-read-only (get-total-credits-minted)
    (var-get total-credits-minted)
)

(define-read-only (get-total-credits-retired)
    (var-get total-credits-retired)
)

(define-read-only (get-credit-counter)
    (var-get credit-counter)
)

(define-read-only (is-producer-registered (producer-id principal))
    (is-some (map-get? energy-producers { producer-id: producer-id }))
)

(define-read-only (is-producer-verified (producer-id principal))
    (match (map-get? energy-producers { producer-id: producer-id })
        producer-data (get is-verified producer-data)
        false
    )
)

;; private functions
(define-private (update-user-credit-balance (user principal) (credit-data (tuple (energy-type (string-ascii 20)) (owner principal) (producer-id principal) (energy-amount-mwh uint) (production-date uint) (mint-date uint) (verification-hash (string-ascii 64)) (is-retired bool) (retirement-date (optional uint)) (location (string-ascii 100)))) (is-adding bool))
    (let ((user-data (default-to {
        total-credits: u0,
        solar-credits: u0,
        wind-credits: u0,
        retired-credits: u0
    } (map-get? user-credits { owner: user })))
          (adjustment (if is-adding u1 (if (> (get total-credits user-data) u0) u1 u0))))
        
        (map-set user-credits
            { owner: user }
            {
                total-credits: (if is-adding 
                    (+ (get total-credits user-data) adjustment)
                    (if (> (get total-credits user-data) u0)
                        (- (get total-credits user-data) adjustment)
                        u0)),
                solar-credits: (if (is-eq (get energy-type credit-data) "solar")
                    (if is-adding 
                        (+ (get solar-credits user-data) adjustment)
                        (if (> (get solar-credits user-data) u0)
                            (- (get solar-credits user-data) adjustment)
                            u0))
                    (get solar-credits user-data)),
                wind-credits: (if (is-eq (get energy-type credit-data) "wind")
                    (if is-adding 
                        (+ (get wind-credits user-data) adjustment)
                        (if (> (get wind-credits user-data) u0)
                            (- (get wind-credits user-data) adjustment)
                            u0))
                    (get wind-credits user-data)),
                retired-credits: (get retired-credits user-data)
            }
        )
        true
    )
)

(define-private (get-next-transfer-id (credit-id uint))
    ;; Simple implementation - returns u1 for now
    ;; In a more complex system, this would track transfer counts per credit
    u1
)
