package inventory

import (
	"context"
	"testing"
	"time"

	"sip-happens/services/core-api/internal/testutil"
)

func TestReconcileJob_FlagsExpiredPendingReservation(t *testing.T) {
	ctx := context.Background()
	tdb, err := testutil.OpenMigratedForTest(ctx, t)
	if err != nil {
		t.Skipf("db not available: %v", err)
	}
	defer func() { _ = tdb.CloseFn() }()

	now := time.Now().UTC()
	expired := now.Add(-10 * time.Minute)
	productID := "prod-reconcile-leak"
	orderID := "ord-reconcile-leak"

	if _, err := tdb.DB.ExecContext(ctx, `
insert into products (id, sku, name, brewery, style, abv, volume_ml, invima_reg, is_active, created_at, updated_at)
values ($1,'RECON-SKU','Reconcile Beer','Brew','IPA',6.0,330,'INVIMA-RECON',true,$2,$2)
`, productID, now); err != nil {
		t.Fatal(err)
	}
	if _, err := tdb.DB.ExecContext(ctx, `
insert into inventory (product_id, on_hand, reserved, safety_stock, updated_at)
values ($1, 10, 2, 0, $2)
`, productID, now); err != nil {
		t.Fatal(err)
	}
	if _, err := tdb.DB.ExecContext(ctx, `
insert into customers (id, ssh_fingerprint, created_at, updated_at)
values ('cust-recon','fp-recon',$1,$1)
`, now); err != nil {
		t.Fatal(err)
	}
	if _, err := tdb.DB.ExecContext(ctx, `
insert into orders (id, display_ref, customer_id, status, subtotal_minor_units, shipping_minor_units, total_minor_units, currency, created_at, updated_at, expires_at)
values ($1,'SH-RECON','cust-recon','PENDING_PAYMENT',0,0,0,'COP',$2,$2,$3)
`, orderID, now, expired); err != nil {
		t.Fatal(err)
	}
	if _, err := tdb.DB.ExecContext(ctx, `
insert into inventory_reservations (order_id, product_id, qty, status, created_at, updated_at)
values ($1,$2,2,'ACTIVE',$3,$3)
`, orderID, productID, now); err != nil {
		t.Fatal(err)
	}

	job := &ReconcileJob{
		DB:          tdb.DB,
		Inventory:   NewSQLRepository(),
		BatchLimit:  50,
		ExpireGrace: 5 * time.Minute,
		Fix:         false,
	}
	fixed, flagged, err := job.RunOnce(ctx, now)
	if err != nil {
		t.Fatalf("RunOnce: %v", err)
	}
	if fixed != 0 {
		t.Fatalf("detect-only run should not fix, got fixed=%d", fixed)
	}
	if flagged < 1 {
		t.Fatalf("expected leaked reservation to be flagged, got flagged=%d", flagged)
	}
}
