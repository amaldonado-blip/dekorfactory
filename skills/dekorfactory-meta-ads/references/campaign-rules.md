# Reglas estratégicas resumidas — Dekorfactory Meta Ads

Referencia rápida de las decisiones clave. Ampliar siempre con el `SKILL.md`.

## Separación de mercados (regla dura)

- Mayorista y minorista NUNCA en la misma campaña.
- Campañas, presupuestos, mensajes y reportes separados por mercado.
- Ángulo mayorista: volumen, surtido, abastecimiento, disponibilidad, rentabilidad, compra para negocio.
- Ángulo minorista: producto, ocasión, promoción, facilidad de compra, urgencia de temporada, entrega, tienda online.

## Configuración base por campaña (un solo mercado)

| Elemento | Valor por defecto |
|---|---|
| Campañas | 1 |
| Conjuntos de anuncios | 2 (principal + prueba) |
| Artes por conjunto | hasta 3 |
| Presupuesto | USD 10/día × 10 días |
| Ubicación | Ecuador (nacional) |
| Destino | WhatsApp API terminado en 35 |
| Gestión de leads | Pancake |
| Medición | CAPI activo |
| Meta | ≥ 80 conversaciones/día |

## Roles de los creativos (hasta 3 por conjunto)

1. **Producto** — protagonismo del producto/colección.
2. **Oferta** — protagonismo de la promoción o incentivo.
3. **Ángulo alternativo** — video corto, carrusel, uso, prueba social o urgencia.

## Fórmulas de presupuesto

```
costo_objetivo_por_conversacion = presupuesto_diario / meta_conversaciones_diarias
conversaciones_proyectadas      = presupuesto_diario / costo_real_por_conversacion
presupuesto_necesario           = meta_conversaciones_diarias * costo_real_por_conversacion
```

Referencia base: `10 / 80 = USD 0.125` por conversación.

Ejemplo: si el costo real es USD 0.25 → ~40 conversaciones/día con USD 10, y ~USD 20/día para llegar a 80 (rendimiento constante).

Escenarios a entregar cuando haya datos: **Conservador / Probable / Excelente**.

## Principios de optimización

- Optimizar por leads útiles, no por métricas de vanidad.
- No juzgar éxito solo por costo bajo; pesar calidad del lead.
- No prometer las 80 conversaciones; calcular viabilidad.
- No cambiar público + creativo + oferta + presupuesto a la vez.
- No pausar ni escalar por una sola métrica aislada.
- Nunca sustituir el histórico propio por benchmarks externos cuando haya datos internos.
- Sin acceso directo a Meta/Pancake: analizar lo que entregue el usuario y decir qué dato falta; no fingir monitoreo.

## Acciones posibles en optimización diaria

mantener · observar · pausar · cambiar creativo · cambiar copy · ajustar audiencia · redistribuir presupuesto · consolidar estructura · escalar · reducir · revisar oferta · revisar fricción (WhatsApp/Pancake/web).

Siempre explicar el porqué.

## Semáforo

- 🟢 Bien: encaminada a meta o mejora clara con señales saludables.
- 🟡 Atención: desviación moderada, aprendizaje insuficiente o métrica clave deteriorándose.
- 🔴 Acción inmediata: gasto ineficiente sostenido, falla de entrega, costo muy lejos de meta o deterioro fuerte de calidad.
