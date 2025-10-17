;; Supply Chain Inventory Manager Smart Contract
;; A comprehensive blockchain-based inventory tracking system that provides real-time stock monitoring,
;; supplier management, automatic reorder alerts, and complete transaction history for supply chain operations.
;; Features include multi-user access control, batch operations, and emergency inventory adjustments.

;; Define the contract owner who has ultimate control over the system
(define-constant contract-owner tx-sender)

;; Error codes for access control violations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u111))

;; Error codes for resource operations
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-ITEM-EXISTS (err u104))
(define-constant ERR-SUPPLIER-DOES-NOT-EXIST (err u105))

;; Error codes for inventory operations
(define-constant ERR-INSUFFICIENT-INVENTORY (err u102))
(define-constant ERR-IDENTICAL-ITEM-TRANSFER (err u110))

;; Error codes for validation failures
(define-constant ERR-INVALID-QUANTITY-VALUE (err u103))
(define-constant ERR-INVALID-PRICE-VALUE (err u106))
(define-constant ERR-INVALID-THRESHOLD-VALUE (err u107))
(define-constant ERR-INVALID-NAME-FORMAT (err u108))
(define-constant ERR-INVALID-DESCRIPTION-FORMAT (err u109))

;; Counter for generating unique item identifiers
(define-data-var item-id-counter uint u1)

;; Counter for generating unique supplier identifiers
(define-data-var supplier-id-counter uint u1)

;; Counter for generating unique transaction identifiers
(define-data-var transaction-id-counter uint u1)

;; Storage for inventory items with all relevant product information
(define-map inventory-records
    { item-id: uint }
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        quantity-in-stock: uint,
        reorder-threshold: uint,
        unit-price: uint,
        supplier-id: uint,
        created-at-block: uint,
        updated-at-block: uint
    }
)

;; Storage for supplier information and contact details
(define-map supplier-records
    { supplier-id: uint }
    {
        company-name: (string-ascii 100),
        contact-info: (string-ascii 100),
        is-active: bool,
        registered-at-block: uint
    }
)

;; Storage for complete transaction history tracking all inventory movements
(define-map transaction-records
    { transaction-id: uint }
    {
        item-id: uint,
        transaction-type: (string-ascii 10),
        quantity: uint,
        executed-at-block: uint,
        executed-by: principal
    }
)

;; Storage for authorized users who can modify inventory
(define-map authorized-users principal bool)

;; Check if a user has permission to perform inventory operations
(define-private (is-authorized (user principal))
    (or 
        (is-eq user contract-owner)
        (default-to false (map-get? authorized-users user))
    )
)

;; Validate that a principal address is not the burn address
(define-private (is-valid-principal (user principal))
    (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Grant inventory management permissions to a new user
(define-public (add-authorized-user (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal user) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-set authorized-users user true))
    )
)

;; Remove inventory management permissions from a user
(define-public (remove-authorized-user (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal user) ERR-INVALID-PRINCIPAL-ADDRESS)
        (ok (map-delete authorized-users user))
    )
)

;; Validate string length is within acceptable range
(define-private (is-valid-string-length (text (string-ascii 200)) (min-len uint) (max-len uint))
    (and (>= (len text) min-len) (<= (len text) max-len))
)

;; Validate supplier company name meets requirements
(define-private (is-valid-company-name (name (string-ascii 100)))
    (is-valid-string-length name u1 u100)
)

;; Validate supplier contact information meets requirements
(define-private (is-valid-contact-info (info (string-ascii 100)))
    (is-valid-string-length info u1 u100)
)

;; Validate product name meets requirements
(define-private (is-valid-product-name (name (string-ascii 50)))
    (is-valid-string-length name u1 u50)
)

;; Validate product description meets requirements
(define-private (is-valid-description (description (string-ascii 200)))
    (is-valid-string-length description u1 u200)
)

;; Check if a number is greater than zero
(define-private (is-positive (value uint))
    (> value u0)
)

;; Check if a number is zero or greater
(define-private (is-non-negative (value uint))
    (>= value u0)
)

;; Verify that a supplier exists in the system
(define-private (supplier-exists (id uint))
    (and 
        (> id u0)
        (< id (var-get supplier-id-counter))
        (is-some (map-get? supplier-records { supplier-id: id }))
    )
)

;; Verify that an inventory item exists in the system
(define-private (item-exists (id uint))
    (and 
        (> id u0)
        (< id (var-get item-id-counter))
        (is-some (map-get? inventory-records { item-id: id }))
    )
)

;; Register a new supplier in the system
(define-public (add-supplier (name (string-ascii 100)) (contact (string-ascii 100)))
    (let ((new-id (var-get supplier-id-counter)))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-company-name name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-valid-contact-info contact) ERR-INVALID-NAME-FORMAT)
        (map-set supplier-records 
            { supplier-id: new-id }
            {
                company-name: name,
                contact-info: contact,
                is-active: true,
                registered-at-block: block-height
            }
        )
        (var-set supplier-id-counter (+ new-id u1))
        (ok new-id)
    )
)

;; Update existing supplier information
(define-public (update-supplier (id uint) (name (string-ascii 100)) (contact (string-ascii 100)) (active bool))
    (let ((existing-supplier (map-get? supplier-records { supplier-id: id })))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (supplier-exists id) ERR-SUPPLIER-DOES-NOT-EXIST)
        (asserts! (is-valid-company-name name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-valid-contact-info contact) ERR-INVALID-NAME-FORMAT)
        (map-set supplier-records 
            { supplier-id: id }
            {
                company-name: name,
                contact-info: contact,
                is-active: active,
                registered-at-block: (get registered-at-block (unwrap-panic existing-supplier))
            }
        )
        (ok true)
    )
)

;; Retrieve supplier information by ID
(define-read-only (get-supplier (id uint))
    (map-get? supplier-records { supplier-id: id })
)

;; Create a new inventory item in the system
(define-public (add-item 
    (name (string-ascii 50)) 
    (description (string-ascii 200)) 
    (initial-quantity uint) 
    (threshold uint) 
    (price uint) 
    (supplier-id uint)
)
    (let ((new-id (var-get item-id-counter)))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-product-name name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-valid-description description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (is-non-negative initial-quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (is-non-negative threshold) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (is-positive price) ERR-INVALID-PRICE-VALUE)
        (asserts! (supplier-exists supplier-id) ERR-SUPPLIER-DOES-NOT-EXIST)
        
        (map-set inventory-records 
            { item-id: new-id }
            {
                name: name,
                description: description,
                quantity-in-stock: initial-quantity,
                reorder-threshold: threshold,
                unit-price: price,
                supplier-id: supplier-id,
                created-at-block: block-height,
                updated-at-block: block-height
            }
        )
        
        (if (> initial-quantity u0)
            (log-transaction new-id "in" initial-quantity)
            true
        )
        
        (var-set item-id-counter (+ new-id u1))
        (ok new-id)
    )
)

;; Update existing item details without changing quantity
(define-public (update-item 
    (id uint) 
    (name (string-ascii 50)) 
    (description (string-ascii 200)) 
    (threshold uint) 
    (price uint)
)
    (let ((existing-item (map-get? inventory-records { item-id: id })))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (item-exists id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-valid-product-name name) ERR-INVALID-NAME-FORMAT)
        (asserts! (is-valid-description description) ERR-INVALID-DESCRIPTION-FORMAT)
        (asserts! (is-non-negative threshold) ERR-INVALID-THRESHOLD-VALUE)
        (asserts! (is-positive price) ERR-INVALID-PRICE-VALUE)
        
        (let ((item-data (unwrap-panic existing-item)))
            (map-set inventory-records 
                { item-id: id }
                {
                    name: name,
                    description: description,
                    quantity-in-stock: (get quantity-in-stock item-data),
                    reorder-threshold: threshold,
                    unit-price: price,
                    supplier-id: (get supplier-id item-data),
                    created-at-block: (get created-at-block item-data),
                    updated-at-block: block-height
                }
            )
        )
        (ok true)
    )
)

;; Retrieve item information by ID
(define-read-only (get-item (id uint))
    (map-get? inventory-records { item-id: id })
)

;; Add stock quantity to an existing item
(define-public (restock-item (id uint) (quantity uint))
    (let ((existing-item (map-get? inventory-records { item-id: id })))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (item-exists id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive quantity) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((item-data (unwrap-panic existing-item)))
            (map-set inventory-records 
                { item-id: id }
                (merge item-data {
                    quantity-in-stock: (+ (get quantity-in-stock item-data) quantity),
                    updated-at-block: block-height
                })
            )
            (log-transaction id "in" quantity)
        )
        (ok true)
    )
)

;; Remove stock quantity from an existing item
(define-public (remove-stock (id uint) (quantity uint))
    (let ((existing-item (map-get? inventory-records { item-id: id })))
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (item-exists id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive quantity) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((item-data (unwrap-panic existing-item)))
            (asserts! (>= (get quantity-in-stock item-data) quantity) ERR-INSUFFICIENT-INVENTORY)
            (map-set inventory-records 
                { item-id: id }
                (merge item-data {
                    quantity-in-stock: (- (get quantity-in-stock item-data) quantity),
                    updated-at-block: block-height
                })
            )
            (log-transaction id "out" quantity)
        )
        (ok true)
    )
)

;; Transfer stock from one item to another
(define-public (transfer-stock (from-id uint) (to-id uint) (quantity uint))
    (let (
        (from-item (map-get? inventory-records { item-id: from-id }))
        (to-item (map-get? inventory-records { item-id: to-id }))
    )
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (item-exists from-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (item-exists to-id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-positive quantity) ERR-INVALID-QUANTITY-VALUE)
        (asserts! (not (is-eq from-id to-id)) ERR-IDENTICAL-ITEM-TRANSFER)
        
        (let (
            (from-data (unwrap-panic from-item))
            (to-data (unwrap-panic to-item))
        )
            (asserts! (>= (get quantity-in-stock from-data) quantity) ERR-INSUFFICIENT-INVENTORY)
            
            (map-set inventory-records 
                { item-id: from-id }
                (merge from-data {
                    quantity-in-stock: (- (get quantity-in-stock from-data) quantity),
                    updated-at-block: block-height
                })
            )
            
            (map-set inventory-records 
                { item-id: to-id }
                (merge to-data {
                    quantity-in-stock: (+ (get quantity-in-stock to-data) quantity),
                    updated-at-block: block-height
                })
            )
            
            (log-transaction from-id "out" quantity)
            (log-transaction to-id "in" quantity)
        )
        (ok true)
    )
)

;; Record a transaction in the history log
(define-private (log-transaction (id uint) (type (string-ascii 10)) (quantity uint))
    (let ((new-id (var-get transaction-id-counter)))
        (map-set transaction-records
            { transaction-id: new-id }
            {
                item-id: id,
                transaction-type: type,
                quantity: quantity,
                executed-at-block: block-height,
                executed-by: tx-sender
            }
        )
        (var-set transaction-id-counter (+ new-id u1))
        true
    )
)

;; Retrieve transaction details by ID
(define-read-only (get-transaction (id uint))
    (map-get? transaction-records { transaction-id: id })
)

;; Check if an item is below its reorder threshold
(define-read-only (is-below-threshold (id uint))
    (match (map-get? inventory-records { item-id: id })
        item-data (< (get quantity-in-stock item-data) (get reorder-threshold item-data))
        false
    )
)

;; Get the current stock quantity for an item
(define-read-only (get-stock-level (id uint))
    (match (map-get? inventory-records { item-id: id })
        item-data (some (get quantity-in-stock item-data))
        none
    )
)

;; Calculate total inventory value for an item
(define-read-only (get-item-value (id uint))
    (match (map-get? inventory-records { item-id: id })
        item-data (some (* (get quantity-in-stock item-data) (get unit-price item-data)))
        none
    )
)

;; Get the next available item ID
(define-read-only (get-next-item-id)
    (var-get item-id-counter)
)

;; Get the next available supplier ID
(define-read-only (get-next-supplier-id)
    (var-get supplier-id-counter)
)

;; Get the next available transaction ID
(define-read-only (get-next-transaction-id)
    (var-get transaction-id-counter)
)

;; Check if a user is authorized
(define-read-only (is-user-authorized (user principal))
    (is-authorized user)
)

;; Batch update reorder thresholds for multiple items
(define-public (batch-update-thresholds (updates (list 10 { item-id: uint, reorder-threshold: uint })))
    (begin
        (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (ok (map apply-threshold-update updates))
    )
)

;; Apply a single threshold update from batch operation
(define-private (apply-threshold-update (update { item-id: uint, reorder-threshold: uint }))
    (let ((id (get item-id update))
          (threshold (get reorder-threshold update))
          (existing-item (map-get? inventory-records { item-id: id })))
        (if (and (item-exists id) (is-non-negative threshold) (is-some existing-item))
            (let ((item-data (unwrap-panic existing-item)))
                (map-set inventory-records 
                    { item-id: id }
                    (merge item-data {
                        reorder-threshold: threshold,
                        updated-at-block: block-height
                    })
                )
                true
            )
            false
        )
    )
)

;; Emergency function to directly set stock quantity (admin only)
(define-public (force-set-quantity (id uint) (quantity uint))
    (let ((existing-item (map-get? inventory-records { item-id: id })))
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (item-exists id) ERR-RESOURCE-NOT-FOUND)
        (asserts! (is-non-negative quantity) ERR-INVALID-QUANTITY-VALUE)
        
        (let ((item-data (unwrap-panic existing-item)))
            (map-set inventory-records 
                { item-id: id }
                (merge item-data {
                    quantity-in-stock: quantity,
                    updated-at-block: block-height
                })
            )
            (log-transaction id "adjust" quantity)
        )
        (ok true)
    )
)