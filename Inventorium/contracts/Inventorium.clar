;; Inventorium - Warehouse Inventory Management Smart Contract
;; A decentralized warehouse and inventory management system

;; Constants
(define-constant warehouse-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-item-missing (err u101))
(define-constant err-insufficient-stock (err u102))
(define-constant err-invalid-quantity (err u103))
(define-constant err-item-exists (err u104))
(define-constant err-permission-denied (err u105))

;; Data Variables
(define-data-var total-items uint u0)
(define-data-var warehouse-closed bool false)

;; Data Maps
(define-map inventory
  { item-id: uint }
  {
    supplier: principal,
    item-type: (string-ascii 64),
    stock-quantity: uint,
    reserved-quantity: uint,
    registered-at: uint,
    available: bool
  }
)

(define-map supplier-inventory
  { supplier: principal }
  { item-count: uint, total-stock: uint }
)

(define-map warehouse-access
  { item-id: uint, worker: principal }
  { can-reserve: bool, reserve-limit: uint }
)

;; Read-only functions
(define-read-only (get-item (item-id uint))
  (map-get? inventory { item-id: item-id })
)

(define-read-only (get-supplier-stats (supplier principal))
  (default-to 
    { item-count: u0, total-stock: u0 }
    (map-get? supplier-inventory { supplier: supplier })
  )
)

(define-read-only (get-total-items)
  (var-get total-items)
)

(define-read-only (is-warehouse-closed)
  (var-get warehouse-closed)
)

(define-read-only (get-access-rights (item-id uint) (worker principal))
  (map-get? warehouse-access { item-id: item-id, worker: worker })
)

(define-read-only (is-warehouse-owner (user principal))
  (is-eq user warehouse-owner)
)

;; Private functions
(define-private (update-supplier-stats (supplier principal) (quantity uint))
  (let
    (
      (current-stats (get-supplier-stats supplier))
      (new-count (+ (get item-count current-stats) u1))
      (new-total (+ (get total-stock current-stats) quantity))
    )
    (map-set supplier-inventory
      { supplier: supplier }
      { item-count: new-count, total-stock: new-total }
    )
  )
)

;; Public functions
(define-public (register-item (item-type (string-ascii 64)) (stock-quantity uint))
  (begin
    (asserts! (not (var-get warehouse-closed)) (err u106))
    (asserts! (> stock-quantity u0) err-invalid-quantity)
    (asserts! (<= (len item-type) u64) (err u107))
    
    (let
      (
        (item-id (+ (var-get total-items) u1))
        (current-block stacks-block-height)
      )
      
      ;; Register new item
      (map-set inventory
        { item-id: item-id }
        {
          supplier: tx-sender,
          item-type: item-type,
          stock-quantity: stock-quantity,
          reserved-quantity: u0,
          registered-at: current-block,
          available: true
        }
      )
      
      ;; Update counters
      (var-set total-items item-id)
      (update-supplier-stats tx-sender stock-quantity)
      
      (ok item-id)
    )
  )
)

(define-public (reserve-stock (item-id uint) (reserve-quantity uint))
  (begin
    (asserts! (not (var-get warehouse-closed)) (err u106))
    (asserts! (> reserve-quantity u0) err-invalid-quantity)
    
    (let
      (
        (item-data (unwrap! (get-item item-id) err-item-missing))
        (current-reserved (get reserved-quantity item-data))
        (total-stock (get stock-quantity item-data))
        (new-reserved (+ current-reserved reserve-quantity))
      )
      
      ;; Verify item is available
      (asserts! (get available item-data) (err u108))
      
      ;; Verify sufficient stock
      (asserts! (<= new-reserved total-stock) err-insufficient-stock)
      
      ;; Check access rights (supplier can always reserve)
      (asserts! 
        (or 
          (is-eq tx-sender (get supplier item-data))
          (match (get-access-rights item-id tx-sender)
            access (and 
              (get can-reserve access)
              (<= reserve-quantity (get reserve-limit access))
            )
            false
          )
        )
        err-permission-denied
      )
      
      ;; Update inventory
      (map-set inventory
        { item-id: item-id }
        (merge item-data { reserved-quantity: new-reserved })
      )
      
      (ok true)
    )
  )
)

(define-public (grant-access (item-id uint) (worker principal) (reserve-limit uint))
  (begin
    (let
      (
        (item-data (unwrap! (get-item item-id) err-item-missing))
      )
      
      ;; Only supplier can grant access
      (asserts! (is-eq tx-sender (get supplier item-data)) err-permission-denied)
      
      ;; Set access rights
      (map-set warehouse-access
        { item-id: item-id, worker: worker }
        { can-reserve: true, reserve-limit: reserve-limit }
      )
      
      (ok true)
    )
  )
)

(define-public (revoke-access (item-id uint) (worker principal))
  (begin
    (let
      (
        (item-data (unwrap! (get-item item-id) err-item-missing))
      )
      
      ;; Only supplier can revoke access
      (asserts! (is-eq tx-sender (get supplier item-data)) err-permission-denied)
      
      ;; Remove access rights
      (map-delete warehouse-access { item-id: item-id, worker: worker })
      
      (ok true)
    )
  )
)

(define-public (discontinue-item (item-id uint))
  (begin
    (let
      (
        (item-data (unwrap! (get-item item-id) err-item-missing))
      )
      
      ;; Only supplier can discontinue
      (asserts! (is-eq tx-sender (get supplier item-data)) err-permission-denied)
      
      ;; Discontinue item
      (map-set inventory
        { item-id: item-id }
        (merge item-data { available: false })
      )
      
      (ok true)
    )
  )
)

(define-public (close-warehouse)
  (begin
    (asserts! (is-eq tx-sender warehouse-owner) err-owner-only)
    (var-set warehouse-closed true)
    (ok true)
  )
)

(define-public (open-warehouse)
  (begin
    (asserts! (is-eq tx-sender warehouse-owner) err-owner-only)
    (var-set warehouse-closed false)
    (ok true)
  )
)

;; Initialize contract
(begin
  (var-set total-items u0)
  (var-set warehouse-closed false)
)