# Esquema de datos de ventas

## Columnas mínimas

El análisis requiere preferiblemente:

- `fecha`: fecha de factura, pedido o venta.
- `cliente`: nombre o código de cliente.
- `vendedor`: vendedor responsable.
- `producto`: SKU, código o descripción.
- `venta`: importe neto de la línea o transacción.

## Columnas opcionales

- `cantidad`: unidades vendidas.
- `ruta`: ruta, zona, territorio o provincia.
- `meta`: presupuesto/meta del vendedor para el periodo.
- `factura`: número de factura/pedido; mejora el cálculo de frecuencia y ticket.

## Sinónimos aceptados

### fecha
fecha, date, fecha_venta, fecha_factura, invoice_date, order_date

### cliente
cliente, customer, customer_name, razon_social, nombre_cliente, codigo_cliente

### vendedor
vendedor, seller, salesperson, asesor, ejecutivo, comercial

### producto
producto, product, item, sku, descripcion, articulo, codigo_producto

### venta
venta, ventas, total, importe, monto, revenue, net_sales, subtotal, valor_venta

### cantidad
cantidad, qty, quantity, unidades, unit, units

### ruta
ruta, route, zona, zone, territorio, territory, provincia, ciudad

### meta
meta, target, presupuesto, budget, cuota, quota

### factura
factura, invoice, invoice_id, pedido, order, order_id, documento, nro_factura

## Reglas

- Convertir fechas a formato fecha y descartar solo las filas cuya fecha sea imposible de interpretar.
- Convertir ventas y cantidades a numérico; ignorar símbolos monetarios y separadores comunes.
- Mantener clientes, vendedores y productos como texto.
- No combinar clientes distintos solo porque sus nombres se parezcan.
- Si no existe número de factura, considerar una compra como la combinación `cliente + fecha` para estimar frecuencia.
- Para rotación, usar `cantidad` si existe. Si no existe, usar número de líneas/transacciones como proxy y declararlo.
- Para metas, evitar sumar una meta repetida en cada línea de venta: tomar el valor máximo por vendedor y periodo cuando parezca duplicado.
