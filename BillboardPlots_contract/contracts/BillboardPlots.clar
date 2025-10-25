;; title: BillboardPlots
;; version: 1.0.0
;; summary: Own high-visibility virtual spaces for programmatic advertising
;; description: A smart contract for managing virtual billboard plots where users can purchase,
;; own, and lease advertising space. Each plot can display ads and generate revenue for owners.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-plot-occupied (err u106))
(define-constant err-invalid-dimensions (err u107))
(define-constant err-lease-expired (err u108))
(define-constant err-lease-active (err u109))

;; data vars
;;
(define-data-var next-plot-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; data maps
;;

;; Plot registry - stores plot metadata
(define-map plots
    { plot-id: uint }
    {
        owner: principal,
        width: uint,
        height: uint,
        location: (string-ascii 100),
        price-per-block: uint,
        visibility-score: uint,
        created-at: uint,
        active: bool
    }
)

;; Current ad campaign on each plot
(define-map plot-ads
    { plot-id: uint }
    {
        advertiser: principal,
        content-uri: (string-ascii 256),
        start-block: uint,
        end-block: uint,
        total-paid: uint
    }
)

;; Revenue tracking for plot owners
(define-map plot-earnings
    { plot-id: uint }
    {
        total-earned: uint,
        withdrawn: uint
    }
)

;; User's owned plots
(define-map user-plots
    { owner: principal, plot-id: uint }
    { exists: bool }
)

;; public functions
;;

;; Create a new billboard plot
(define-public (create-plot (width uint) (height uint) (location (string-ascii 100)) (price-per-block uint) (visibility-score uint))
    (let
        (
            (plot-id (var-get next-plot-id))
        )
        ;; Validate dimensions
        (asserts! (and (> width u0) (> height u0)) err-invalid-dimensions)
        (asserts! (> price-per-block u0) err-invalid-price)

        ;; Create the plot
        (map-set plots
            { plot-id: plot-id }
            {
                owner: tx-sender,
                width: width,
                height: height,
                location: location,
                price-per-block: price-per-block,
                visibility-score: visibility-score,
                created-at: stacks-block-height,
                active: true
            }
        )

        ;; Initialize earnings
        (map-set plot-earnings
            { plot-id: plot-id }
            { total-earned: u0, withdrawn: u0 }
        )

        ;; Add to user's plots
        (map-set user-plots
            { owner: tx-sender, plot-id: plot-id }
            { exists: true }
        )

        ;; Increment plot counter
        (var-set next-plot-id (+ plot-id u1))

        (ok plot-id)
    )
)

;; Purchase advertising space on a plot
(define-public (purchase-ad-space (plot-id uint) (content-uri (string-ascii 256)) (duration-blocks uint))
    (let
        (
            (plot (unwrap! (map-get? plots { plot-id: plot-id }) err-not-found))
            (price-per-block (get price-per-block plot))
            (total-cost (* price-per-block duration-blocks))
            (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u100))
            (owner-payment (- total-cost platform-fee))
            (current-ad (map-get? plot-ads { plot-id: plot-id }))
        )
        ;; Check if plot is active
        (asserts! (get active plot) err-not-found)

        ;; Check if there's an active ad
        (match current-ad
            ad (asserts! (>= stacks-block-height (get end-block ad)) err-plot-occupied)
            true
        )

        ;; Transfer payment from advertiser
        (try! (stx-transfer? total-cost tx-sender (get owner plot)))

        ;; Set the new ad
        (map-set plot-ads
            { plot-id: plot-id }
            {
                advertiser: tx-sender,
                content-uri: content-uri,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration-blocks),
                total-paid: owner-payment
            }
        )

        ;; Update earnings
        (match (map-get? plot-earnings { plot-id: plot-id })
            earnings (map-set plot-earnings
                { plot-id: plot-id }
                {
                    total-earned: (+ (get total-earned earnings) owner-payment),
                    withdrawn: (get withdrawn earnings)
                }
            )
            false
        )

        (ok true)
    )
)

;; Update plot price
(define-public (update-plot-price (plot-id uint) (new-price-per-block uint))
    (let
        (
            (plot (unwrap! (map-get? plots { plot-id: plot-id }) err-not-found))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender (get owner plot)) err-unauthorized)
        (asserts! (> new-price-per-block u0) err-invalid-price)

        ;; Update price
        (map-set plots
            { plot-id: plot-id }
            (merge plot { price-per-block: new-price-per-block })
        )

        (ok true)
    )
)

;; Transfer plot ownership
(define-public (transfer-plot (plot-id uint) (new-owner principal))
    (let
        (
            (plot (unwrap! (map-get? plots { plot-id: plot-id }) err-not-found))
            (current-ad (map-get? plot-ads { plot-id: plot-id }))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender (get owner plot)) err-unauthorized)

        ;; Check no active ad
        (match current-ad
            ad (asserts! (>= stacks-block-height (get end-block ad)) err-lease-active)
            true
        )

        ;; Remove from current owner's plots
        (map-delete user-plots { owner: tx-sender, plot-id: plot-id })

        ;; Add to new owner's plots
        (map-set user-plots
            { owner: new-owner, plot-id: plot-id }
            { exists: true }
        )

        ;; Update plot owner
        (map-set plots
            { plot-id: plot-id }
            (merge plot { owner: new-owner })
        )

        (ok true)
    )
)

;; Deactivate a plot
(define-public (deactivate-plot (plot-id uint))
    (let
        (
            (plot (unwrap! (map-get? plots { plot-id: plot-id }) err-not-found))
            (current-ad (map-get? plot-ads { plot-id: plot-id }))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender (get owner plot)) err-unauthorized)

        ;; Check no active ad
        (match current-ad
            ad (asserts! (>= stacks-block-height (get end-block ad)) err-lease-active)
            true
        )

        ;; Deactivate plot
        (map-set plots
            { plot-id: plot-id }
            (merge plot { active: false })
        )

        (ok true)
    )
)

;; Reactivate a plot
(define-public (reactivate-plot (plot-id uint))
    (let
        (
            (plot (unwrap! (map-get? plots { plot-id: plot-id }) err-not-found))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender (get owner plot)) err-unauthorized)

        ;; Reactivate plot
        (map-set plots
            { plot-id: plot-id }
            (merge plot { active: true })
        )

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u20) err-invalid-price) ;; Max 20% fee
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; read only functions
;;

;; Get plot details
(define-read-only (get-plot (plot-id uint))
    (map-get? plots { plot-id: plot-id })
)

;; Get current ad on a plot
(define-read-only (get-plot-ad (plot-id uint))
    (map-get? plot-ads { plot-id: plot-id })
)

;; Get plot earnings
(define-read-only (get-plot-earnings (plot-id uint))
    (map-get? plot-earnings { plot-id: plot-id })
)

;; Check if user owns a plot
(define-read-only (is-plot-owner (owner principal) (plot-id uint))
    (match (map-get? plots { plot-id: plot-id })
        plot (is-eq owner (get owner plot))
        false
    )
)

;; Get total plots created
(define-read-only (get-total-plots)
    (- (var-get next-plot-id) u1)
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

;; Check if plot has active ad
(define-read-only (has-active-ad (plot-id uint))
    (match (map-get? plot-ads { plot-id: plot-id })
        ad (< stacks-block-height (get end-block ad))
        false
    )
)

;; Get ad time remaining
(define-read-only (get-ad-time-remaining (plot-id uint))
    (match (map-get? plot-ads { plot-id: plot-id })
        ad (if (< stacks-block-height (get end-block ad))
                (ok (- (get end-block ad) stacks-block-height))
                (ok u0)
            )
        err-not-found
    )
)

;; Calculate ad cost for duration
(define-read-only (calculate-ad-cost (plot-id uint) (duration-blocks uint))
    (match (map-get? plots { plot-id: plot-id })
        plot (ok (* (get price-per-block plot) duration-blocks))
        err-not-found
    )
)

;; private functions
;;
