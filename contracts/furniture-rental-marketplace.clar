;; Rental Furniture NFT Marketplace
;; A decentralized platform for renting furniture via NFT access passes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-rented (err u102))
(define-constant err-insufficient-payment (err u103))
(define-constant err-not-available (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-rental-not-active (err u106))
(define-constant err-already-returned (err u107))
(define-constant err-invalid-duration (err u108))
(define-constant err-invalid-rating (err u109))
(define-constant err-already-rated (err u110))
(define-constant err-rental-still-active (err u111))
(define-constant err-invalid-deposit (err u112))

;; Data Variables
(define-data-var furniture-id-nonce uint u0)
(define-data-var rental-id-nonce uint u0)
(define-data-var rental-pass-nonce uint u0)

;; Data Maps

;; Furniture listings
(define-map furniture-items
  { furniture-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    condition: (string-ascii 20),
    daily-rate: uint,
    deposit-required: uint,
    available: bool,
    total-rentals: uint,
    total-revenue: uint,
    average-rating: uint,
    rating-count: uint
  }
)

;; NFT ownership for furniture items
(define-map furniture-ownership
  { furniture-id: uint }
  { owner: principal }
)

;; Active rentals
(define-map rentals
  { rental-id: uint }
  {
    furniture-id: uint,
    renter: principal,
    owner: principal,
    start-block: uint,
    end-block: uint,
    daily-rate: uint,
    total-payment: uint,
    deposit-amount: uint,
    returned: bool,
    return-block: uint,
    renter-rating: uint,
    owner-rating: uint,
    rated-by-renter: bool,
    rated-by-owner: bool
  }
)

;; Rental pass NFTs (access tokens)
(define-map rental-passes
  { pass-id: uint }
  {
    rental-id: uint,
    furniture-id: uint,
    holder: principal,
    active: bool
  }
)

;; Map renter to their active rental pass
(define-map active-rental-pass
  { renter: principal, furniture-id: uint }
  { pass-id: uint, rental-id: uint }
)

;; Rental history for each furniture item
(define-map furniture-rental-history
  { furniture-id: uint, index: uint }
  { rental-id: uint }
)

;; Counter for rental history
(define-map furniture-history-count
  { furniture-id: uint }
  { count: uint }
)

;; Renter history
(define-map renter-rental-history
  { renter: principal, index: uint }
  { rental-id: uint }
)

;; Counter for renter history
(define-map renter-history-count
  { renter: principal }
  { count: uint }
)

;; Deposit escrow
(define-map deposit-escrow
  { rental-id: uint }
  { amount: uint, claimed: bool }
)

;; NFT definitions
(define-non-fungible-token furniture-nft uint)
(define-non-fungible-token rental-pass-nft uint)

;; Private Functions

(define-private (add-to-furniture-history (furniture-id uint) (rental-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? furniture-history-count { furniture-id: furniture-id }))))
    )
    (map-set furniture-rental-history
      { furniture-id: furniture-id, index: current-count }
      { rental-id: rental-id }
    )
    (map-set furniture-history-count
      { furniture-id: furniture-id }
      { count: (+ current-count u1) }
    )
    (ok true)
  )
)

(define-private (add-to-renter-history (renter principal) (rental-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? renter-history-count { renter: renter }))))
    )
    (map-set renter-rental-history
      { renter: renter, index: current-count }
      { rental-id: rental-id }
    )
    (map-set renter-history-count
      { renter: renter }
      { count: (+ current-count u1) }
    )
    (ok true)
  )
)

(define-private (calculate-total-payment (daily-rate uint) (duration uint))
  (* daily-rate duration)
)

(define-private (update-furniture-rating (furniture-id uint) (new-rating uint))
  (let
    (
      (furniture (unwrap! (map-get? furniture-items { furniture-id: furniture-id }) (err err-not-found)))
      (current-total (* (get average-rating furniture) (get rating-count furniture)))
      (new-count (+ (get rating-count furniture) u1))
      (new-total (+ current-total new-rating))
      (new-average (/ new-total new-count))
    )
    (map-set furniture-items
      { furniture-id: furniture-id }
      (merge furniture {
        average-rating: new-average,
        rating-count: new-count
      })
    )
    (ok true)
  )
)

;; Public Functions

;; List new furniture for rent
(define-public (list-furniture
  (name (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (condition (string-ascii 20))
  (daily-rate uint)
  (deposit-required uint))
  (let
    (
      (new-furniture-id (+ (var-get furniture-id-nonce) u1))
    )
    (asserts! (> daily-rate u0) (err u108))
    (asserts! (> deposit-required u0) (err u112))
    
    (unwrap! (nft-mint? furniture-nft new-furniture-id tx-sender) (err u113))
    
    (map-set furniture-items
      { furniture-id: new-furniture-id }
      {
        owner: tx-sender,
        name: name,
        description: description,
        category: category,
        condition: condition,
        daily-rate: daily-rate,
        deposit-required: deposit-required,
        available: true,
        total-rentals: u0,
        total-revenue: u0,
        average-rating: u0,
        rating-count: u0
      }
    )
    
    (map-set furniture-ownership
      { furniture-id: new-furniture-id }
      { owner: tx-sender }
    )
    
    (var-set furniture-id-nonce new-furniture-id)
    (ok new-furniture-id)
  )
)

;; Update furniture availability status
(define-public (update-furniture-status (furniture-id uint) (available bool))
  (let
    (
      (furniture (unwrap! (map-get? furniture-items { furniture-id: furniture-id }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender (get owner furniture)) (err err-unauthorized))
    
    (map-set furniture-items
      { furniture-id: furniture-id }
      (merge furniture { available: available })
    )
    (ok true)
  )
)

;; Rent furniture item
(define-public (rent-furniture (furniture-id uint) (duration-blocks uint))
  (let
    (
      (furniture (unwrap! (map-get? furniture-items { furniture-id: furniture-id }) err-not-found))
      (new-rental-id (+ (var-get rental-id-nonce) u1))
      (new-pass-id (+ (var-get rental-pass-nonce) u1))
      (total-cost (calculate-total-payment (get daily-rate furniture) duration-blocks))
      (total-payment (+ total-cost (get deposit-required furniture)))
      (end-block (+ stacks-block-height duration-blocks))
    )
    (begin
      (asserts! (get available furniture) err-not-available)
      (asserts! (> duration-blocks u0) err-invalid-duration)
      (asserts! (not (is-eq tx-sender (get owner furniture))) err-unauthorized)
      
      (match (stx-transfer? total-payment tx-sender (as-contract tx-sender))
      success-transfer
      (match (nft-mint? rental-pass-nft new-pass-id tx-sender)
        success-nft
        (begin
          ;; Create rental record
          (map-set rentals
            { rental-id: new-rental-id }
            {
              furniture-id: furniture-id,
              renter: tx-sender,
              owner: (get owner furniture),
              start-block: stacks-block-height,
              end-block: end-block,
              daily-rate: (get daily-rate furniture),
              total-payment: total-cost,
              deposit-amount: (get deposit-required furniture),
              returned: false,
              return-block: u0,
              renter-rating: u0,
              owner-rating: u0,
              rated-by-renter: false,
              rated-by-owner: false
            }
          )
          
          ;; Store deposit in escrow
          (map-set deposit-escrow
            { rental-id: new-rental-id }
            { amount: (get deposit-required furniture), claimed: false }
          )
          
          ;; Create rental pass
          (map-set rental-passes
            { pass-id: new-pass-id }
            {
              rental-id: new-rental-id,
              furniture-id: furniture-id,
              holder: tx-sender,
              active: true
            }
          )
          
          ;; Set active rental pass for renter
          (map-set active-rental-pass
            { renter: tx-sender, furniture-id: furniture-id }
            { pass-id: new-pass-id, rental-id: new-rental-id }
          )
          
          ;; Update furniture availability
          (map-set furniture-items
            { furniture-id: furniture-id }
            (merge furniture { available: false })
          )
          
          ;; Add to history
          (unwrap-panic (add-to-furniture-history furniture-id new-rental-id))
          (unwrap-panic (add-to-renter-history tx-sender new-rental-id))
          
          ;; Update counters
          (var-set rental-id-nonce new-rental-id)
          (var-set rental-pass-nonce new-pass-id)
          
          (ok new-rental-id)
        )
        nft-error (err u114)
      )
      transfer-error (err u115)
      )
    )
  )
)

;; Return furniture and process refund
(define-public (return-furniture (rental-id uint))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
      (furniture (unwrap! (map-get? furniture-items { furniture-id: (get furniture-id rental) }) err-not-found))
      (escrow (unwrap! (map-get? deposit-escrow { rental-id: rental-id }) err-not-found))
    )
    (begin
      (asserts! (is-eq tx-sender (get renter rental)) err-unauthorized)
      (asserts! (not (get returned rental)) err-already-returned)
      
      ;; Transfer payment to furniture owner
      (unwrap! (as-contract (stx-transfer? (get total-payment rental) tx-sender (get owner rental))) (err u116))
      
      ;; Refund deposit to renter if not claimed
      (if (not (get claimed escrow))
        (begin
          (unwrap! (as-contract (stx-transfer? (get deposit-amount rental) tx-sender (get renter rental))) (err u117))
          (map-set deposit-escrow
            { rental-id: rental-id }
            { amount: (get amount escrow), claimed: true }
          )
        )
        true
      )
      
      ;; Update rental record
      (map-set rentals
        { rental-id: rental-id }
        (merge rental {
          returned: true,
          return-block: stacks-block-height
        })
      )
      
      ;; Update furniture
      (map-set furniture-items
        { furniture-id: (get furniture-id rental) }
        (merge furniture {
          available: true,
          total-rentals: (+ (get total-rentals furniture) u1),
          total-revenue: (+ (get total-revenue furniture) (get total-payment rental))
        })
      )
      
      ;; Deactivate rental pass
      (match (map-get? active-rental-pass { renter: tx-sender, furniture-id: (get furniture-id rental) })
        pass-info
        (map-set rental-passes
          { pass-id: (get pass-id pass-info) }
          (merge (unwrap-panic (map-get? rental-passes { pass-id: (get pass-id pass-info) }))
            { active: false }
          )
        )
        true
      )
      
      (ok true)
    )
  )
)

;; Rate rental experience
(define-public (rate-rental (rental-id uint) (rating uint) (rating-for-owner bool))
  (let
    (
      (rental (unwrap! (map-get? rentals { rental-id: rental-id }) (err err-not-found)))
    )
    (asserts! (and (>= rating u1) (<= rating u5)) (err err-invalid-rating))
    (asserts! (get returned rental) (err err-rental-still-active))
    
    (if rating-for-owner
      ;; Renter rating the owner/furniture
      (begin
        (asserts! (is-eq tx-sender (get renter rental)) (err err-unauthorized))
        (asserts! (not (get rated-by-renter rental)) (err err-already-rated))
        
        (map-set rentals
          { rental-id: rental-id }
          (merge rental {
            owner-rating: rating,
            rated-by-renter: true
          })
        )
        
        (try! (update-furniture-rating (get furniture-id rental) rating))
        (ok true)
      )
      ;; Owner rating the renter
      (begin
        (asserts! (is-eq tx-sender (get owner rental)) (err err-unauthorized))
        (asserts! (not (get rated-by-owner rental)) (err err-already-rated))
        
        (map-set rentals
          { rental-id: rental-id }
          (merge rental {
            renter-rating: rating,
            rated-by-owner: true
          })
        )
        (ok true)
      )
    )
  )
)

;; Remove furniture listing
(define-public (remove-listing (furniture-id uint))
  (let
    (
      (furniture (unwrap! (map-get? furniture-items { furniture-id: furniture-id }) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender (get owner furniture)) (err err-unauthorized))
    (asserts! (get available furniture) (err err-already-rented))
    
    (map-delete furniture-items { furniture-id: furniture-id })
    (ok true)
  )
)

;; Read-only Functions

;; Get furniture details
(define-read-only (get-furniture-details (furniture-id uint))
  (ok (map-get? furniture-items { furniture-id: furniture-id }))
)

;; Get rental details
(define-read-only (get-rental-details (rental-id uint))
  (ok (map-get? rentals { rental-id: rental-id }))
)

;; Get furniture rental history
(define-read-only (get-furniture-history (furniture-id uint) (index uint))
  (ok (map-get? furniture-rental-history { furniture-id: furniture-id, index: index }))
)

;; Get renter history
(define-read-only (get-renter-history (renter principal) (index uint))
  (ok (map-get? renter-rental-history { renter: renter, index: index }))
)

;; Get rental pass details
(define-read-only (get-rental-pass (pass-id uint))
  (ok (map-get? rental-passes { pass-id: pass-id }))
)

;; Check if rental is active
(define-read-only (is-rental-active (rental-id uint))
  (match (map-get? rentals { rental-id: rental-id })
    rental
    (ok (and
      (not (get returned rental))
      (<= stacks-block-height (get end-block rental))
    ))
    (ok false)
  )
)

;; Get active rental pass for renter and furniture
(define-read-only (get-active-pass (renter principal) (furniture-id uint))
  (ok (map-get? active-rental-pass { renter: renter, furniture-id: furniture-id }))
)

;; Get furniture history count
(define-read-only (get-furniture-history-count (furniture-id uint))
  (ok (default-to u0 (get count (map-get? furniture-history-count { furniture-id: furniture-id }))))
)

;; Get renter history count
(define-read-only (get-renter-history-count (renter principal))
  (ok (default-to u0 (get count (map-get? renter-history-count { renter: renter }))))
)

;; Get current furniture ID nonce
(define-read-only (get-furniture-nonce)
  (ok (var-get furniture-id-nonce))
)

;; Get current rental ID nonce
(define-read-only (get-rental-nonce)
  (ok (var-get rental-id-nonce))
)

;; Get deposit escrow info
(define-read-only (get-deposit-info (rental-id uint))
  (ok (map-get? deposit-escrow { rental-id: rental-id }))
)

;; title: furniture-rental-marketplace
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

