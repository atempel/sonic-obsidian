# queue/

Referências salvas e ainda não incorporadas ao projeto (notas de áudio, links, prints, docs do Notion). Um arquivo por referência: `AAAA-MM-DD-slug.md`.

```
# <título>
Status: Pending | Ingested | Parked (<motivo>)
Fonte: <link ou caminho>
Resumo: <2–3 linhas>
Destino provável: <spec / PRD / DECISIONS / design>
```

Listar pendentes: `grep -l "Status: Pending" queue/*.md`

`Parked` = estacionado de propósito, com o motivo e a decisão entre parênteses (ex.: `Parked (depois dos experimentos — DECISIONS 2026-11-27)`). Rodadas **não escolhem** stubs `Parked` (o passo 5 da skill `rodada` só pega `Pending`); o item volta a `Pending` quando o motivo deixar de valer.
