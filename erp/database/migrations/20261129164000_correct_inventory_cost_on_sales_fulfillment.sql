-- Correct inventory valuation when fulfilling a sales order.
-- Stock issues must use the product's cost price, not its customer selling price.
CREATE OR REPLACE FUNCTION private.fulfill_sales_order(p_order_id uuid, p_warehouse_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_order public.sales_orders%rowtype;
  v_line record;
  v_org uuid;
  v_unit_cost numeric(14,2);
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_order
  FROM public.sales_orders
  WHERE id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order not found';
  END IF;

  v_org := v_order.organization_id;

  IF NOT private.has_org_role(v_org, ARRAY['owner','admin','manager','sales']) THEN
    RAISE EXCEPTION 'Access denied';
  END IF;

  IF v_order.status NOT IN ('confirmed','processing') THEN
    RAISE EXCEPTION 'Only confirmed or processing orders can be fulfilled';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.warehouses
    WHERE id = p_warehouse_id AND organization_id = v_org AND active
  ) THEN
    RAISE EXCEPTION 'Active warehouse not found';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.sales_order_items
    WHERE organization_id = v_org AND order_id = p_order_id
  ) THEN
    RAISE EXCEPTION 'Order has no detail lines';
  END IF;

  FOR v_line IN
    SELECT * FROM public.sales_order_items
    WHERE organization_id = v_org AND order_id = p_order_id
  LOOP
    IF v_line.product_id IS NOT NULL THEN
      SELECT COALESCE(p.cost_price, 0)
      INTO v_unit_cost
      FROM public.products p
      WHERE p.id = v_line.product_id
        AND p.organization_id = v_org;

      IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not found in this workspace';
      END IF;

      PERFORM private.post_stock_movement(
        v_line.product_id,
        p_warehouse_id,
        'issue',
        v_line.quantity,
        v_unit_cost,
        'Evasione ordine ' || v_order.order_number
      );
    END IF;
  END LOOP;

  PERFORM set_config('orvex.sales_order_transition', 'on', true);

  UPDATE public.sales_orders
  SET status = 'fulfilled'
  WHERE id = p_order_id;

  INSERT INTO public.finance_transactions(
    organization_id, kind, category, description, amount,
    transaction_date, status, created_by, customer_id, reference_code
  )
  VALUES (
    v_org, 'income', 'Vendite',
    'Ordine vendita ' || v_order.order_number || ' · da incassare',
    v_order.total, current_date, 'draft', auth.uid(),
    v_order.customer_id, v_order.order_number
  );

  RETURN p_order_id;
END;
$function$;
