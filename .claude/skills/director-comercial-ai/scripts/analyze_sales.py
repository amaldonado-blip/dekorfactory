#!/usr/bin/env python3
import argparse, json, math, re, unicodedata
from pathlib import Path
from datetime import datetime

import pandas as pd
import numpy as np

SYNONYMS = {
    'date':['fecha','date','fecha_venta','fecha_factura','invoice_date','order_date'],
    'customer':['cliente','customer','customer_name','razon_social','nombre_cliente','codigo_cliente'],
    'seller':['vendedor','seller','salesperson','asesor','ejecutivo','comercial'],
    'product':['producto','product','item','sku','descripcion','articulo','codigo_producto'],
    'sales':['venta','ventas','total','importe','monto','revenue','net_sales','subtotal','valor_venta'],
    'qty':['cantidad','qty','quantity','unidades','unit','units'],
    'route':['ruta','route','zona','zone','territorio','territory','provincia','ciudad'],
    'target':['meta','target','presupuesto','budget','cuota','quota'],
    'invoice':['factura','invoice','invoice_id','pedido','order','order_id','documento','nro_factura'],
}


def norm(s):
    s = ''.join(c for c in unicodedata.normalize('NFKD', str(s)) if not unicodedata.combining(c))
    s = re.sub(r'[^a-zA-Z0-9]+','_',s.strip().lower()).strip('_')
    return s


def detect_columns(df):
    normalized = {norm(c): c for c in df.columns}
    found = {}
    for key, aliases in SYNONYMS.items():
        for a in aliases:
            if norm(a) in normalized:
                found[key] = normalized[norm(a)]
                break
    return found


def parse_num(s):
    if pd.api.types.is_numeric_dtype(s):
        return pd.to_numeric(s, errors='coerce')
    x = s.astype(str).str.replace(r'[^0-9,\.\-]','', regex=True)
    # Heuristic: comma decimal only when no dot and one/two decimals.
    mask = x.str.contains(',', regex=False) & ~x.str.contains('.', regex=False)
    x.loc[mask] = x.loc[mask].str.replace(',','.', regex=False)
    x.loc[~mask] = x.loc[~mask].str.replace(',','', regex=False)
    return pd.to_numeric(x, errors='coerce')


def load_file(path):
    p = Path(path)
    if p.suffix.lower() == '.csv':
        try:
            return pd.read_csv(p)
        except UnicodeDecodeError:
            return pd.read_csv(p, encoding='latin1')
    if p.suffix.lower() in ('.xlsx','.xls'):
        return pd.read_excel(p)
    raise ValueError(f'Formato no soportado: {p.suffix}')


def money(x):
    return None if pd.isna(x) else round(float(x),2)


def pct(x):
    return None if pd.isna(x) or math.isinf(x) else round(float(x)*100,1)


def records(df, n=20):
    return json.loads(df.head(n).to_json(orient='records', date_format='iso'))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('files', nargs='+')
    ap.add_argument('--output', default='analysis.json')
    args = ap.parse_args()

    frames=[]; mappings=[]
    for f in args.files:
        raw = load_file(f)
        cols = detect_columns(raw)
        mappings.append({'file':str(f),'columns':cols})
        missing=[k for k in ['date','customer','sales'] if k not in cols]
        if missing:
            raise SystemExit(f"Faltan columnas críticas en {f}: {', '.join(missing)}")
        d=pd.DataFrame()
        for k,c in cols.items(): d[k]=raw[c]
        d['source_file']=Path(f).name
        frames.append(d)
    df=pd.concat(frames, ignore_index=True)
    df['date']=pd.to_datetime(df['date'], errors='coerce', dayfirst=True)
    df['sales']=parse_num(df['sales'])
    if 'qty' in df: df['qty']=parse_num(df['qty'])
    if 'target' in df: df['target']=parse_num(df['target'])
    for c in ['customer','seller','product','route','invoice']:
        if c in df: df[c]=df[c].astype(str).str.strip()
    df=df.dropna(subset=['date','customer','sales']).sort_values('date')
    if df.empty: raise SystemExit('No hay filas válidas después de normalizar los datos.')

    min_date,max_date=df.date.min(),df.date.max()
    total=df.sales.sum()
    df['month']=df.date.dt.to_period('M').astype(str)
    df['week']=df.date.dt.to_period('W').astype(str)

    monthly=df.groupby('month',as_index=False).sales.sum().sort_values('month')
    monthly['growth']=monthly.sales.pct_change()
    last_growth = monthly.growth.iloc[-1] if len(monthly)>1 else np.nan

    cust=df.groupby('customer').agg(sales=('sales','sum'), last_purchase=('date','max'), first_purchase=('date','min')).reset_index()
    cust['days_since_last']=(max_date-cust.last_purchase).dt.days
    if 'invoice' in df:
        purchases=df[['customer','invoice','date']].drop_duplicates().groupby('customer').size().rename('purchases')
    else:
        purchases=df[['customer','date']].drop_duplicates().groupby('customer').size().rename('purchases')
    cust=cust.merge(purchases,on='customer',how='left')
    intervals=[]
    for c,g in df[['customer','date']].drop_duplicates().groupby('customer'):
        dates=g.date.sort_values()
        gaps=dates.diff().dt.days.dropna()
        intervals.append((c, gaps.mean() if len(gaps) else np.nan))
    gapdf=pd.DataFrame(intervals,columns=['customer','avg_days_between'])
    cust=cust.merge(gapdf,on='customer',how='left')
    cust['inactive']=((cust.avg_days_between.notna()) & (cust.days_since_last > cust.avg_days_between*1.5)) | (cust.days_since_last>45)
    cust=cust.sort_values('sales',ascending=False)

    by_seller=pd.DataFrame()
    if 'seller' in df:
        by_seller=df.groupby('seller').agg(sales=('sales','sum'),customers=('customer','nunique')).reset_index()
        by_seller['avg_ticket_proxy']=by_seller.sales/by_seller.customers.replace(0,np.nan)
        if 'target' in df:
            targets=df.groupby('seller').target.max().reset_index()
            by_seller=by_seller.merge(targets,on='seller',how='left')
            by_seller['compliance_pct']=by_seller.sales/by_seller.target.replace(0,np.nan)*100
        by_seller=by_seller.sort_values('sales',ascending=False)

    by_product=pd.DataFrame()
    if 'product' in df:
        agg={'sales':('sales','sum')}
        if 'qty' in df: agg['rotation']=('qty','sum')
        else: agg['rotation']=('product','size')
        by_product=df.groupby('product').agg(**agg).reset_index().sort_values('rotation',ascending=False)

    top_prod_by_customer=[]
    if 'product' in df:
        temp=df.groupby(['customer','product']).agg(sales=('sales','sum'),rotation=(('qty' if 'qty' in df else 'product'),('sum' if 'qty' in df else 'size'))).reset_index()
        temp=temp.sort_values(['customer','rotation','sales'],ascending=[True,False,False])
        top=temp.groupby('customer').head(3)
        top_prod_by_customer=records(top,100)

    by_route=pd.DataFrame()
    if 'route' in df:
        by_route=df.groupby('route').agg(sales=('sales','sum'),customers=('customer','nunique')).reset_index()
        by_route['sales_per_customer']=by_route.sales/by_route.customers.replace(0,np.nan)
        by_route=by_route.sort_values('sales',ascending=False)

    # Concentration
    top5_share = cust.head(5).sales.sum()/total if total else np.nan
    top10_share = cust.head(10).sales.sum()/total if total else np.nan

    # Use the latest reasonably complete month as projection base. If the latest
    # observation is before day 25, treat that month as partial when possible.
    projection_monthly = monthly.copy()
    if max_date.day < 25 and len(monthly) > 1:
        projection_monthly = monthly.iloc[:-1].copy()
    last_month_sales=float(projection_monthly.sales.iloc[-1])
    fixed_month=last_month_sales*1.20
    fixed_quarter=last_month_sales*3*1.20
    fixed_year=last_month_sales*12*1.20

    # Automatic projection: blend 3-month moving average and linear recent trend, clamped to sensible bounds.
    vals=projection_monthly.sales.astype(float).values
    ma3=float(np.mean(vals[-3:])) if len(vals)>=1 else last_month_sales
    if len(vals)>=3:
        x=np.arange(min(6,len(vals)))
        y=vals[-len(x):]
        slope=np.polyfit(x,y,1)[0]
        trend_next=float(y[-1]+slope)
    elif len(vals)>=2:
        trend_next=float(vals[-1]+(vals[-1]-vals[-2]))
    else:
        trend_next=last_month_sales
    auto_month=0.65*ma3+0.35*trend_next
    lower=max(0,last_month_sales*0.70); upper=last_month_sales*1.50
    auto_month=min(max(auto_month,lower),upper)
    auto_quarter=auto_month*3
    auto_year=auto_month*12

    inactive = cust[cust.inactive].copy().sort_values('sales',ascending=False)
    output={
        'period':{'from':str(min_date.date()),'to':str(max_date.date()),'rows':int(len(df)),'files':len(args.files)},
        'column_mappings':mappings,
        'kpis':{
            'total_sales':money(total),
            'unique_customers':int(df.customer.nunique()),
            'unique_sellers':int(df.seller.nunique()) if 'seller' in df else None,
            'unique_products':int(df['product'].nunique()) if 'product' in df else None,
            'latest_month_growth_pct':pct(last_growth),
            'top5_customer_concentration_pct':pct(top5_share),
            'top10_customer_concentration_pct':pct(top10_share),
            'inactive_customers':int(inactive.customer.nunique())
        },
        'monthly_sales':records(monthly,100),
        'customer_ranking':records(cust[['customer','sales','purchases','avg_days_between','days_since_last','inactive']],50),
        'inactive_customers':records(inactive[['customer','sales','purchases','avg_days_between','days_since_last']],50),
        'seller_performance':records(by_seller,50) if not by_seller.empty else [],
        'product_rotation':records(by_product,50) if not by_product.empty else [],
        'top_products_by_customer':top_prod_by_customer,
        'route_performance':records(by_route,50) if not by_route.empty else [],
        'projections':{
            'fixed_20pct':{'next_month':money(fixed_month),'next_quarter':money(fixed_quarter),'next_year':money(fixed_year)},
            'automatic':{'next_month':money(auto_month),'next_quarter':money(auto_quarter),'next_year':money(auto_year),
                         'method':'65% promedio móvil de hasta 3 meses + 35% tendencia reciente, con límites prudenciales de 70%-150% del último mes'}
        },
        'limitations':[
            'La proyección automática es una estimación y no una garantía.',
            'La estacionalidad requiere suficiente historial mensual para ser confiable.',
            'Sin meta/presupuesto no existe cumplimiento presupuestario real.',
            'Sin tiempos, distancias o visitas no se puede medir eficiencia geográfica de rutas.'
        ]
    }
    Path(args.output).write_text(json.dumps(output,ensure_ascii=False,indent=2),encoding='utf-8')
    print(args.output)

if __name__=='__main__':
    main()
