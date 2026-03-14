;; title: cotton_gin_operations_registry
;; version: 1.0.0
;; summary: Smart contract for Cotton Gin Operations Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map gin-operators { gin-id: uint } { owner: principal, name: (string-ascii 100), location: (string-ascii 100), established: uint, active: bool })
(define-map cotton-batches { batch-id: uint } { gin-id: uint, weight: uint, quality-grade: (string-ascii 20), processing-date: uint, status: (string-ascii 20) })
(define-map operator-permissions { operator: principal } { gin-id: uint, can-process: bool, can-report: bool })

(define-data-var next-gin-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var total-cotton-processed uint u0)

(define-public (register-gin-operator (name (string-ascii 100)) (location (string-ascii 100)))
  (let ((gin-id (var-get next-gin-id)))
    (if (map-insert gin-operators { gin-id: gin-id } { owner: tx-sender, name: name, location: location, established: burn-block-height, active: true })
      (begin
        (var-set next-gin-id (+ gin-id u1))
        (ok gin-id))
      (err ERR-ALREADY-EXISTS))))

(define-public (record-cotton-batch (gin-id uint) (weight uint) (quality-grade (string-ascii 20)))
  (let ((batch-id (var-get next-batch-id)))
    (match (map-get? gin-operators { gin-id: gin-id })
      gin-data
        (if (is-eq (get owner gin-data) tx-sender)
          (begin
            (map-insert cotton-batches { batch-id: batch-id } { gin-id: gin-id, weight: weight, quality-grade: quality-grade, processing-date: burn-block-height, status: "processed" })
            (var-set next-batch-id (+ batch-id u1))
            (var-set total-cotton-processed (+ (var-get total-cotton-processed) weight))
            (ok batch-id))
          (err ERR-UNAUTHORIZED))
      (err ERR-NOT-FOUND))))

(define-public (grant-operator-permission (operator principal) (gin-id uint) (can-process bool) (can-report bool))
  (match (map-get? gin-operators { gin-id: gin-id })
    gin-data
      (if (is-eq (get owner gin-data) tx-sender)
        (begin
          (map-set operator-permissions { operator: operator } { gin-id: gin-id, can-process: can-process, can-report: can-report })
          (ok true))
        (err ERR-UNAUTHORIZED))
    (err ERR-NOT-FOUND)))

(define-public (update-gin-status (gin-id uint) (active bool))
  (match (map-get? gin-operators { gin-id: gin-id })
    gin-data
      (if (is-eq (get owner gin-data) tx-sender)
        (begin
          (map-set gin-operators { gin-id: gin-id } (merge gin-data { active: active }))
          (ok true))
        (err ERR-UNAUTHORIZED))
    (err ERR-NOT-FOUND)))

(define-read-only (get-gin-details (gin-id uint))
  (map-get? gin-operators { gin-id: gin-id }))

(define-read-only (get-batch-info (batch-id uint))
  (map-get? cotton-batches { batch-id: batch-id }))

(define-read-only (get-total-cotton-processed)
  (ok (var-get total-cotton-processed)))
