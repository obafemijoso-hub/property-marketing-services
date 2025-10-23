;; Property Marketing Services Platform
;; Manages listing syndication, advertising campaigns, lead generation, and performance tracking

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u101))
(define-constant ERR-LISTING-NOT-FOUND (err u102))
(define-constant ERR-LEAD-NOT-FOUND (err u103))

;; Data variables
(define-data-var campaign-counter uint u0)

;; Data maps
(define-map campaigns
    uint
    {
        property-id: (string-ascii 100),
        marketer: principal,
        client: principal,
        campaign-type: (string-ascii 50),
        budget: uint,
        start-date: uint,
        end-date: uint,
        status: (string-ascii 20),
        listing-count: uint,
        lead-count: uint
    }
)

(define-map listings
    {campaign-id: uint, listing-id: uint}
    {
        platform: (string-ascii 50),
        listing-url: (string-ascii 200),
        syndication-date: uint,
        view-count: uint,
        click-count: uint
    }
)

(define-map leads
    {campaign-id: uint, lead-id: uint}
    {
        lead-name: (string-ascii 100),
        contact-info: (string-ascii 100),
        source-platform: (string-ascii 50),
        lead-quality: (string-ascii 20),
        captured-date: uint
    }
)

(define-map campaign-listing-counter uint uint)
(define-map campaign-lead-counter uint uint)

;; Public functions
(define-public (create-campaign (property-id (string-ascii 100)) (marketer principal) (client principal) (campaign-type (string-ascii 50)) (budget uint) (start-date uint) (end-date uint))
    (let
        (
            (campaign-id (+ (var-get campaign-counter) u1))
        )
        (map-set campaigns campaign-id {
            property-id: property-id,
            marketer: marketer,
            client: client,
            campaign-type: campaign-type,
            budget: budget,
            start-date: start-date,
            end-date: end-date,
            status: "active",
            listing-count: u0,
            lead-count: u0
        })
        (var-set campaign-counter campaign-id)
        (map-set campaign-listing-counter campaign-id u0)
        (map-set campaign-lead-counter campaign-id u0)
        (ok campaign-id)
    )
)

(define-public (add-listing (campaign-id uint) (platform (string-ascii 50)) (listing-url (string-ascii 200)))
    (let
        (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (listing-counter (default-to u0 (map-get? campaign-listing-counter campaign-id)))
            (new-listing-id (+ listing-counter u1))
        )
        (asserts! (is-eq tx-sender (get marketer campaign)) ERR-NOT-AUTHORIZED)
        
        (map-set listings {campaign-id: campaign-id, listing-id: new-listing-id} {
            platform: platform,
            listing-url: listing-url,
            syndication-date: stacks-block-height,
            view-count: u0,
            click-count: u0
        })
        
        (map-set campaign-listing-counter campaign-id new-listing-id)
        (map-set campaigns campaign-id (merge campaign {listing-count: new-listing-id}))
        (ok new-listing-id)
    )
)

(define-public (update-listing-metrics (campaign-id uint) (listing-id uint) (view-count uint) (click-count uint))
    (let
        (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (listing (unwrap! (map-get? listings {campaign-id: campaign-id, listing-id: listing-id}) ERR-LISTING-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get marketer campaign)) ERR-NOT-AUTHORIZED)
        
        (map-set listings {campaign-id: campaign-id, listing-id: listing-id}
            (merge listing {
                view-count: view-count,
                click-count: click-count
            }))
        (ok true)
    )
)

(define-public (add-lead (campaign-id uint) (lead-name (string-ascii 100)) (contact-info (string-ascii 100)) (source-platform (string-ascii 50)) (lead-quality (string-ascii 20)))
    (let
        (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
            (lead-counter (default-to u0 (map-get? campaign-lead-counter campaign-id)))
            (new-lead-id (+ lead-counter u1))
        )
        (asserts! (is-eq tx-sender (get marketer campaign)) ERR-NOT-AUTHORIZED)
        
        (map-set leads {campaign-id: campaign-id, lead-id: new-lead-id} {
            lead-name: lead-name,
            contact-info: contact-info,
            source-platform: source-platform,
            lead-quality: lead-quality,
            captured-date: stacks-block-height
        })
        
        (map-set campaign-lead-counter campaign-id new-lead-id)
        (map-set campaigns campaign-id (merge campaign {lead-count: new-lead-id}))
        (ok new-lead-id)
    )
)

(define-public (complete-campaign (campaign-id uint))
    (let
        (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get marketer campaign)) ERR-NOT-AUTHORIZED)
        
        (map-set campaigns campaign-id (merge campaign {status: "completed"}))
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

(define-read-only (get-listing (campaign-id uint) (listing-id uint))
    (map-get? listings {campaign-id: campaign-id, listing-id: listing-id})
)

(define-read-only (get-lead (campaign-id uint) (lead-id uint))
    (map-get? leads {campaign-id: campaign-id, lead-id: lead-id})
)

(define-read-only (get-campaign-count)
    (var-get campaign-counter)
)

