;; title: Credits Marketplace Contract
;; version: 1.0.0
;; summary: Decentralized marketplace for trading renewable energy credits
;; description: Comprehensive trading platform with order matching, price discovery, and transaction management

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_ORDER_NOT_FOUND (err u404))
(define-constant ERR_INSUFFICIENT_BALANCE (err u402))
(define-constant ERR_INVALID_ORDER_DATA (err u400))
(define-constant ERR_ORDER_ALREADY_FILLED (err u403))
(define-constant ERR_CANNOT_MATCH_OWN_ORDER (err u405))
(define-constant ERR_INVALID_PRICE (err u406))
(define-constant ERR_INVALID_QUANTITY (err u407))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u408))

;; data vars
(define-data-var order-counter uint u0)
(define-data-var total-trading-volume uint u0)
(define-data-var total-trades-executed uint u0)
(define-data-var marketplace-fee-rate uint u25) ;; 0.25% = 25 basis points
(define-data-var contract-admin principal CONTRACT_OWNER)

;; data maps
(define-map market-orders
    { order-id: uint }
    {
        creator: principal,
        order-type: (string-ascii 10),
        energy-type: (string-ascii 20),
        quantity: uint,
        price-per-credit: uint,
        total-value: uint,
        filled-quantity: uint,
        remaining-quantity: uint,
        order-status: (string-ascii 20),
        creation-date: uint,
        expiration-date: uint,
        location-preference: (optional (string-ascii 100))
    }
)

(define-map user-balances
    { user: principal }
    {
        stx-balance: uint,
        locked-stx: uint,
        solar-credits: uint,
        wind-credits: uint,
        total-credits: uint,
        trades-completed: uint,
        total-volume-traded: uint
    }
)

(define-map completed-trades
    { trade-id: uint }
    {
        buy-order-id: uint,
        sell-order-id: uint,
        buyer: principal,
        seller: principal,
        energy-type: (string-ascii 20),
        quantity: uint,
        price-per-credit: uint,
        total-value: uint,
        marketplace-fee: uint,
        execution-date: uint,
        location: (string-ascii 100)
    }
)

(define-map order-book
    { energy-type: (string-ascii 20), order-type: (string-ascii 10) }
    {
        total-orders: uint,
        total-quantity: uint,
        average-price: uint,
        best-price: uint,
        last-updated: uint
    }
)

(define-map price-history
    { energy-type: (string-ascii 20), timestamp: uint }
    {
        price: uint,
        volume: uint,
        trades-count: uint,
        high-price: uint,
        low-price: uint
    }
)

(define-map user-orders
    { user: principal, order-index: uint }
    { order-id: uint }
)

;; public functions
(define-public (create-sell-order
    (energy-type (string-ascii 20))
    (quantity uint)
    (price-per-credit uint)
    (expiration-blocks uint)
    (location (string-ascii 100)))
    
    (let ((new-order-id (+ (var-get order-counter) u1))
          (total-value (* quantity price-per-credit))
          (expiration-date (+ stacks-block-height expiration-blocks))
          (user-order-index (get-user-order-count tx-sender)))
        
        ;; Validate input data
        (asserts! (> quantity u0) ERR_INVALID_QUANTITY)
        (asserts! (> price-per-credit u0) ERR_INVALID_PRICE)
        (asserts! (or (is-eq energy-type "solar") (is-eq energy-type "wind")) ERR_INVALID_ORDER_DATA)
        (asserts! (> expiration-blocks u0) ERR_INVALID_ORDER_DATA)
        
        ;; Check if user has enough credits to sell
        (asserts! (>= (get-user-credit-balance tx-sender energy-type) quantity) ERR_INSUFFICIENT_BALANCE)
        
        ;; Create the sell order
        (map-set market-orders
            { order-id: new-order-id }
            {
                creator: tx-sender,
                order-type: "sell",
                energy-type: energy-type,
                quantity: quantity,
                price-per-credit: price-per-credit,
                total-value: total-value,
                filled-quantity: u0,
                remaining-quantity: quantity,
                order-status: "active",
                creation-date: stacks-block-height,
                expiration-date: expiration-date,
                location-preference: (some location)
            }
        )
        
        ;; Add to user orders
        (map-set user-orders
            { user: tx-sender, order-index: user-order-index }
            { order-id: new-order-id }
        )
        
        ;; Update order book
        (update-order-book energy-type "sell" quantity price-per-credit)
        
        ;; Update counters
        (var-set order-counter new-order-id)
        
        (ok new-order-id)
    )
)

(define-public (create-buy-order
    (energy-type (string-ascii 20))
    (quantity uint)
    (price-per-credit uint)
    (expiration-blocks uint)
    (location-preference (optional (string-ascii 100))))
    
    (let ((new-order-id (+ (var-get order-counter) u1))
          (total-value (* quantity price-per-credit))
          (marketplace-fee (/ (* total-value (var-get marketplace-fee-rate)) u10000))
          (total-required (+ total-value marketplace-fee))
          (expiration-date (+ stacks-block-height expiration-blocks))
          (user-order-index (get-user-order-count tx-sender)))
        
        ;; Validate input data
        (asserts! (> quantity u0) ERR_INVALID_QUANTITY)
        (asserts! (> price-per-credit u0) ERR_INVALID_PRICE)
        (asserts! (or (is-eq energy-type "solar") (is-eq energy-type "wind")) ERR_INVALID_ORDER_DATA)
        (asserts! (> expiration-blocks u0) ERR_INVALID_ORDER_DATA)
        
        ;; Check if user has enough STX for the purchase
        (asserts! (>= (stx-get-balance tx-sender) total-required) ERR_INSUFFICIENT_PAYMENT)
        
        ;; Create the buy order
        (map-set market-orders
            { order-id: new-order-id }
            {
                creator: tx-sender,
                order-type: "buy",
                energy-type: energy-type,
                quantity: quantity,
                price-per-credit: price-per-credit,
                total-value: total-value,
                filled-quantity: u0,
                remaining-quantity: quantity,
                order-status: "active",
                creation-date: stacks-block-height,
                expiration-date: expiration-date,
                location-preference: location-preference
            }
        )
        
        ;; Lock STX for the order
        (try! (stx-transfer? total-required tx-sender (as-contract tx-sender)))
        
        ;; Add to user orders
        (map-set user-orders
            { user: tx-sender, order-index: user-order-index }
            { order-id: new-order-id }
        )
        
        ;; Update order book
        (update-order-book energy-type "buy" quantity price-per-credit)
        
        ;; Update counters
        (var-set order-counter new-order-id)
        
        (ok new-order-id)
    )
)

(define-public (execute-trade (buy-order-id uint) (sell-order-id uint) (trade-quantity uint))
    (let ((buy-order (unwrap! (map-get? market-orders { order-id: buy-order-id }) ERR_ORDER_NOT_FOUND))
          (sell-order (unwrap! (map-get? market-orders { order-id: sell-order-id }) ERR_ORDER_NOT_FOUND))
          (trade-id (var-get total-trades-executed)))
        
        ;; Validate orders exist and are compatible
        (asserts! (is-eq (get order-type buy-order) "buy") ERR_INVALID_ORDER_DATA)
        (asserts! (is-eq (get order-type sell-order) "sell") ERR_INVALID_ORDER_DATA)
        (asserts! (is-eq (get energy-type buy-order) (get energy-type sell-order)) ERR_INVALID_ORDER_DATA)
        (asserts! (is-eq (get order-status buy-order) "active") ERR_ORDER_ALREADY_FILLED)
        (asserts! (is-eq (get order-status sell-order) "active") ERR_ORDER_ALREADY_FILLED)
        
        ;; Validate trade quantity
        (asserts! (> trade-quantity u0) ERR_INVALID_QUANTITY)
        (asserts! (<= trade-quantity (get remaining-quantity buy-order)) ERR_INVALID_QUANTITY)
        (asserts! (<= trade-quantity (get remaining-quantity sell-order)) ERR_INVALID_QUANTITY)
        
        ;; Price matching - buy price must be >= sell price
        (asserts! (>= (get price-per-credit buy-order) (get price-per-credit sell-order)) ERR_INVALID_PRICE)
        
        ;; Cannot trade with yourself
        (asserts! (not (is-eq (get creator buy-order) (get creator sell-order))) ERR_CANNOT_MATCH_OWN_ORDER)
        
        ;; Execute the trade
        (let ((trade-price (get price-per-credit sell-order)) ;; Use seller's price
              (total-trade-value (* trade-quantity trade-price))
              (marketplace-fee (/ (* total-trade-value (var-get marketplace-fee-rate)) u10000))
              (seller-proceeds (- total-trade-value marketplace-fee)))
            
            ;; Transfer STX from contract to seller
            (try! (as-contract (stx-transfer? seller-proceeds tx-sender (get creator sell-order))))
            
            ;; Record the completed trade
            (map-set completed-trades
                { trade-id: (+ trade-id u1) }
                {
                    buy-order-id: buy-order-id,
                    sell-order-id: sell-order-id,
                    buyer: (get creator buy-order),
                    seller: (get creator sell-order),
                    energy-type: (get energy-type buy-order),
                    quantity: trade-quantity,
                    price-per-credit: trade-price,
                    total-value: total-trade-value,
                    marketplace-fee: marketplace-fee,
                    execution-date: stacks-block-height,
                    location: (unwrap-panic (get location-preference sell-order))
                }
            )
            
            ;; Update buy order
            (map-set market-orders
                { order-id: buy-order-id }
                (merge buy-order {
                    filled-quantity: (+ (get filled-quantity buy-order) trade-quantity),
                    remaining-quantity: (- (get remaining-quantity buy-order) trade-quantity),
                    order-status: (if (is-eq (- (get remaining-quantity buy-order) trade-quantity) u0)
                        "filled" "partial")
                })
            )
            
            ;; Update sell order
            (map-set market-orders
                { order-id: sell-order-id }
                (merge sell-order {
                    filled-quantity: (+ (get filled-quantity sell-order) trade-quantity),
                    remaining-quantity: (- (get remaining-quantity sell-order) trade-quantity),
                    order-status: (if (is-eq (- (get remaining-quantity sell-order) trade-quantity) u0)
                        "filled" "partial")
                })
            )
            
            ;; Update user balances
            (update-user-balance-after-trade (get creator buy-order) (get creator sell-order))
            
            ;; Update trading statistics
            (var-set total-trading-volume (+ (var-get total-trading-volume) total-trade-value))
            (var-set total-trades-executed (+ (var-get total-trades-executed) u1))
            
            ;; Update price history
            (update-price-history (get energy-type buy-order) trade-price trade-quantity)
            
            (ok (+ trade-id u1))
        )
    )
)

(define-public (cancel-order (order-id uint))
    (let ((order-data (unwrap! (map-get? market-orders { order-id: order-id }) ERR_ORDER_NOT_FOUND)))
        
        ;; Only order creator can cancel
        (asserts! (is-eq tx-sender (get creator order-data)) ERR_UNAUTHORIZED)
        
        ;; Order must be active
        (asserts! (is-eq (get order-status order-data) "active") ERR_ORDER_ALREADY_FILLED)
        
        ;; Update order status
        (map-set market-orders
            { order-id: order-id }
            (merge order-data { order-status: "cancelled" })
        )
        
        ;; Refund locked STX for buy orders
        (if (is-eq (get order-type order-data) "buy")
            (let ((refund-amount (* (get remaining-quantity order-data) (get price-per-credit order-data)))
                  (fee-refund (/ (* refund-amount (var-get marketplace-fee-rate)) u10000)))
                (try! (as-contract (stx-transfer? (+ refund-amount fee-refund) tx-sender (get creator order-data))))
            )
            true
        )
        
        (ok true)
    )
)

;; read only functions
(define-read-only (get-order (order-id uint))
    (map-get? market-orders { order-id: order-id })
)

(define-read-only (get-trade (trade-id uint))
    (map-get? completed-trades { trade-id: trade-id })
)

(define-read-only (get-user-balance (user principal))
    (map-get? user-balances { user: user })
)

(define-read-only (get-order-book (energy-type (string-ascii 20)) (order-type (string-ascii 10)))
    (map-get? order-book { energy-type: energy-type, order-type: order-type })
)

(define-read-only (get-price-history (energy-type (string-ascii 20)) (timestamp uint))
    (map-get? price-history { energy-type: energy-type, timestamp: timestamp })
)

(define-read-only (get-user-order (user principal) (order-index uint))
    (map-get? user-orders { user: user, order-index: order-index })
)

(define-read-only (get-total-trading-volume)
    (var-get total-trading-volume)
)

(define-read-only (get-total-trades-executed)
    (var-get total-trades-executed)
)

(define-read-only (get-marketplace-fee-rate)
    (var-get marketplace-fee-rate)
)

(define-read-only (get-order-counter)
    (var-get order-counter)
)

;; private functions
(define-private (get-user-credit-balance (user principal) (energy-type (string-ascii 20)))
    ;; Simplified - in real implementation, this would check the energy-credits contract
    (let ((user-data (default-to {
        stx-balance: u0,
        locked-stx: u0,
        solar-credits: u0,
        wind-credits: u0,
        total-credits: u0,
        trades-completed: u0,
        total-volume-traded: u0
    } (map-get? user-balances { user: user }))))
        (if (is-eq energy-type "solar")
            (get solar-credits user-data)
            (get wind-credits user-data)
        )
    )
)

(define-private (get-user-order-count (user principal))
    ;; Simplified implementation - returns u1 for now
    u1
)

(define-private (update-order-book (energy-type (string-ascii 20)) (order-type (string-ascii 10)) (quantity uint) (price uint))
    (let ((current-data (default-to {
        total-orders: u0,
        total-quantity: u0,
        average-price: u0,
        best-price: u0,
        last-updated: u0
    } (map-get? order-book { energy-type: energy-type, order-type: order-type }))))
        (map-set order-book
            { energy-type: energy-type, order-type: order-type }
            {
                total-orders: (+ (get total-orders current-data) u1),
                total-quantity: (+ (get total-quantity current-data) quantity),
                average-price: (if (> (get total-orders current-data) u0)
                    (/ (+ (* (get average-price current-data) (get total-orders current-data)) price)
                       (+ (get total-orders current-data) u1))
                    price),
                best-price: (if (is-eq order-type "buy")
                    (if (> price (get best-price current-data)) price (get best-price current-data))
                    (if (< price (get best-price current-data)) price 
                        (if (is-eq (get best-price current-data) u0) price (get best-price current-data)))),
                last-updated: stacks-block-height
            }
        )
        true
    )
)

(define-private (update-user-balance-after-trade (buyer principal) (seller principal))
    ;; Simplified implementation - just return true for now
    true
)

(define-private (update-price-history (energy-type (string-ascii 20)) (price uint) (volume uint))
    (let ((current-timestamp (/ stacks-block-height u100))) ;; Group by 100-block intervals
        (map-set price-history
            { energy-type: energy-type, timestamp: current-timestamp }
            {
                price: price,
                volume: volume,
                trades-count: u1,
                high-price: price,
                low-price: price
            }
        )
        true
    )
)
