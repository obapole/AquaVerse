;; AquaVerse - ERC-721 equivalent NFT contract for Stacks blockchain
;; A marine exploration system with discovery, diving, and ocean trading

;; Define the NFT
(define-non-fungible-token aqua-pearl uint)

;; Constants
(define-constant tide-keeper tx-sender)
(define-constant err-keeper-only (err u100))
(define-constant err-not-pearl-owner (err u101))
(define-constant err-pearl-not-found (err u102))
(define-constant err-tide-locked (err u103))
(define-constant err-max-depth-reached (err u104))
(define-constant err-dive-limit-exceeded (err u105))
(define-constant err-tide-calm (err u106))
(define-constant err-invalid-wave (err u107))
(define-constant err-pearl-exists (err u108))
(define-constant err-insufficient-drops (err u109))
(define-constant err-flow-blocked (err u110))

;; Data variables
(define-data-var last-pearl-id uint u0)
(define-data-var tide-base-uri (string-ascii 256) "https://api.aquaverse.ocean/pearls/")
(define-data-var tide-locked bool false)
(define-data-var max-depth uint u10000)
(define-data-var tide-active bool true)
(define-data-var wave-rate uint u500) ;; 5% = 500 basis points
(define-data-var tide-pool principal tx-sender)
(define-data-var drop-cost uint u0) ;; Price in microSTX

;; Data maps
(define-map pearl-registry uint {
    mark: (string-ascii 64),
    reef: (string-ascii 256),
    current: (string-ascii 256),
    traits: (string-ascii 512)
})

(define-map flow-permits {owner: principal, diver: principal} bool)
(define-map pearl-divers uint principal)
(define-map owner-pearl-count principal uint)
(define-map tide-divers principal bool)
(define-map pearl-bid uint uint)
(define-map pearl-reef uint bool)

;; Private functions
(define-private (is-pearl-owner (pearl-id uint) (user principal))
    (is-eq user (unwrap! (nft-get-owner? aqua-pearl pearl-id) false)))

(define-private (is-flow-permitted (owner principal) (diver principal))
    (default-to false (map-get? flow-permits {owner: owner, diver: diver})))

(define-private (is-pearl-diver (pearl-id uint) (user principal))
    (match (map-get? pearl-divers pearl-id)
        diver (is-eq diver user)
        false))

(define-private (is-tide-diver (user principal))
    (default-to false (map-get? tide-divers user)))

(define-private (update-owner-pearl-count (owner principal) (delta int))
    (let ((current-count (default-to u0 (map-get? owner-pearl-count owner))))
        (if (> delta 0)
            (map-set owner-pearl-count owner (+ current-count (to-uint delta)))
            (map-set owner-pearl-count owner (if (>= current-count (to-uint (- delta))) 
                                                (- current-count (to-uint (- delta))) 
                                                u0)))))

(define-private (calculate-wave (bid uint))
    (/ (* bid (var-get wave-rate)) u10000))

(define-private (add-tide-diver-helper (user principal))
    (map-set tide-divers user true))

;; Read-only functions
(define-read-only (get-last-pearl-id)
    (ok (var-get last-pearl-id)))

(define-read-only (get-pearl-uri (pearl-id uint))
    (ok (concat (var-get tide-base-uri) "pearl")))

(define-read-only (get-pearl-owner (pearl-id uint))
    (ok (nft-get-owner? aqua-pearl pearl-id)))

(define-read-only (get-pearl-registry (pearl-id uint))
    (map-get? pearl-registry pearl-id))

(define-read-only (get-max-depth)
    (ok (var-get max-depth)))

(define-read-only (get-tide-base-uri)
    (ok (var-get tide-base-uri)))

(define-read-only (get-tide-status)
    (ok (var-get tide-active)))

(define-read-only (get-wave-info)
    (ok {rate: (var-get wave-rate), pool: (var-get tide-pool)}))

(define-read-only (get-drop-cost)
    (ok (var-get drop-cost)))

(define-read-only (pearl-balance-of (owner principal))
    (ok (default-to u0 (map-get? owner-pearl-count owner))))

(define-read-only (get-pearl-diver (pearl-id uint))
    (map-get? pearl-divers pearl-id))

(define-read-only (is-flow-for-all (owner principal) (diver principal))
    (is-flow-permitted owner diver))

(define-read-only (total-pearls-found)
    (ok (var-get last-pearl-id)))

(define-read-only (get-pearl-bid (pearl-id uint))
    (map-get? pearl-bid pearl-id))

(define-read-only (is-pearl-reef-active (pearl-id uint))
    (default-to false (map-get? pearl-reef pearl-id)))

;; Public functions

;; Find a new pearl NFT (keeper only)
(define-public (find-pearl (recipient principal) (mark (string-ascii 64)) (reef (string-ascii 256)) (current (string-ascii 256)) (traits (string-ascii 512)))
    (let 
        (
            (pearl-id (+ (var-get last-pearl-id) u1))
            (find-cost (var-get drop-cost))
        )
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (asserts! (var-get tide-active) err-tide-calm)
        (asserts! (<= pearl-id (var-get max-depth)) err-max-depth-reached)
        (if (> find-cost u0)
            (try! (stx-transfer? find-cost tx-sender (var-get tide-pool)))
            true)
        (try! (nft-mint? aqua-pearl pearl-id recipient))
        (map-set pearl-registry pearl-id {
            mark: mark,
            reef: reef, 
            current: current,
            traits: traits
        })
        (update-owner-pearl-count recipient 1)
        (var-set last-pearl-id pearl-id)
        (ok pearl-id)))

;; Public pearl finding (for tide divers or open tide)
(define-public (public-find-pearl (mark (string-ascii 64)) (reef (string-ascii 256)) (current (string-ascii 256)) (traits (string-ascii 512)))
    (let 
        (
            (pearl-id (+ (var-get last-pearl-id) u1))
            (find-cost (var-get drop-cost))
        )
        (asserts! (var-get tide-active) err-tide-calm)
        (asserts! (or (is-tide-diver tx-sender) (is-eq (var-get drop-cost) u0)) err-keeper-only)
        (asserts! (<= pearl-id (var-get max-depth)) err-max-depth-reached)
        (if (> find-cost u0)
            (try! (stx-transfer? find-cost tx-sender (var-get tide-pool)))
            true)
        (try! (nft-mint? aqua-pearl pearl-id tx-sender))
        (map-set pearl-registry pearl-id {
            mark: mark,
            reef: reef, 
            current: current,
            traits: traits
        })
        (update-owner-pearl-count tx-sender 1)
        (var-set last-pearl-id pearl-id)
        (ok pearl-id)))

;; Flow pearl NFT (enhanced with reef check)
(define-public (flow-pearl (pearl-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (var-get tide-active) err-tide-calm)
        (asserts! (not (is-pearl-reef-active pearl-id)) err-flow-blocked)
        (asserts! (or (is-pearl-owner pearl-id tx-sender) 
                     (is-flow-permitted sender tx-sender)
                     (is-pearl-diver pearl-id tx-sender))
                 err-not-pearl-owner)
        (update-owner-pearl-count sender -1)
        (update-owner-pearl-count recipient 1)
        (map-delete pearl-divers pearl-id)
        (nft-transfer? aqua-pearl pearl-id sender recipient)))

;; Safe flow with log
(define-public (safe-flow-pearl (pearl-id uint) (sender principal) (recipient principal) (log (buff 34)))
    (begin
        (try! (flow-pearl pearl-id sender recipient))
        (print log)
        (ok true)))

;; Authorize specific pearl
(define-public (authorize-pearl-diver (pearl-id uint) (delegate principal))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (ok (map-set pearl-divers pearl-id delegate))))

;; Set flow permission
(define-public (set-flow-permit (diver principal) (permitted bool))
    (ok (map-set flow-permits {owner: tx-sender, diver: diver} permitted)))

;; Sink pearl
(define-public (sink-pearl (pearl-id uint))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (asserts! (not (is-pearl-reef-active pearl-id)) err-flow-blocked)
        (update-owner-pearl-count owner -1)
        (map-delete pearl-registry pearl-id)
        (map-delete pearl-divers pearl-id)
        (map-delete pearl-bid pearl-id)
        (map-delete pearl-reef pearl-id)
        (nft-burn? aqua-pearl pearl-id owner)))

;; Marketplace functions
(define-public (list-pearl (pearl-id uint) (price uint))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (asserts! (> price u0) err-invalid-wave)
        (ok (map-set pearl-bid pearl-id price))))

(define-public (unlist-pearl (pearl-id uint))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (ok (map-delete pearl-bid pearl-id))))

(define-public (buy-pearl (pearl-id uint))
    (let 
        (
            (owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found))
            (sale-price (unwrap! (map-get? pearl-bid pearl-id) err-pearl-not-found))
            (platform-wave (calculate-wave sale-price))
            (owner-payment (- sale-price platform-wave))
        )
        (asserts! (not (is-eq tx-sender owner)) err-not-pearl-owner)
        (try! (stx-transfer? platform-wave tx-sender (var-get tide-pool)))
        (try! (stx-transfer? owner-payment tx-sender owner))
        (try! (flow-pearl pearl-id owner tx-sender))
        (map-delete pearl-bid pearl-id)
        (ok true)))

;; Admin functions

(define-public (calm-tide)
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set tide-active false))))

(define-public (stir-tide)
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set tide-active true))))

(define-public (set-drop-cost (new-cost uint))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set drop-cost new-cost))))

(define-public (add-tide-diver (user principal))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (map-set tide-divers user true))))

(define-public (remove-tide-diver (user principal))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (map-delete tide-divers user))))

(define-public (batch-add-divers (users (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (map add-tide-diver-helper users))))

(define-public (activate-reef (pearl-id uint))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (ok (map-set pearl-reef pearl-id true))))

(define-public (deactivate-reef (pearl-id uint))
    (let ((owner (unwrap! (nft-get-owner? aqua-pearl pearl-id) err-pearl-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-pearl-owner)
        (ok (map-delete pearl-reef pearl-id))))

(define-public (set-wave-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (asserts! (<= new-rate u2000) err-invalid-wave)
        (ok (var-set wave-rate new-rate))))

(define-public (set-tide-pool (new-pool principal))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set tide-pool new-pool))))

(define-public (emergency-withdraw)
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (let ((balance (stx-get-balance (as-contract tx-sender))))
            (if (> balance u0)
                (match (stx-transfer? balance (as-contract tx-sender) tide-keeper)
                    success (ok balance)
                    error (err error))
                (ok u0)))))

(define-public (set-tide-base-uri (new-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (asserts! (not (var-get tide-locked)) err-tide-locked)
        (ok (var-set tide-base-uri new-uri))))

(define-public (lock-tide)
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set tide-locked true))))

(define-public (set-max-depth (new-depth uint))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (ok (var-set max-depth new-depth))))

(define-public (batch-find (recipient principal) (count uint) (base-mark (string-ascii 50)) (reef (string-ascii 256)) (current (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender tide-keeper) err-keeper-only)
        (asserts! (<= count u10) err-dive-limit-exceeded)
        (asserts! (<= (+ (var-get last-pearl-id) count) (var-get max-depth)) err-max-depth-reached)
        (fold batch-find-fold (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {
            recipient: recipient,
            base-mark: base-mark,
            reef: reef,
            current: current,
            count: count,
            done: u0,
            success: true
        })
        (ok count)))

(define-private (batch-find-fold (n uint) (data {recipient: principal, base-mark: (string-ascii 50), reef: (string-ascii 256), current: (string-ascii 256), count: uint, done: uint, success: bool}))
    (if (and (get success data) (<= (+ (get done data) u1) (get count data)))
        (let ((pearl-mark (default-to "Pearl" (as-max-len? (concat (get base-mark data) " ") u64))))
            (match (find-pearl (get recipient data) pearl-mark (get reef data) (get current data) "")
                success (merge data {done: (+ (get done data) u1)})
                error (merge data {success: false})))
        data))

;; Initialize contract
(begin
    (print "AquaVerse NFT contract deployed successfully")
    (print {tide-keeper: tide-keeper, max-depth: (var-get max-depth)}))