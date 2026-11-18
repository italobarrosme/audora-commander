# Decisões vivas — <nome do projeto>

> Decisões técnicas duráveis promovidas de nós entregues no sync da validate
> (IA propõe no roteiro, humano aprova no portão). 1 linha por decisão —
> grep-ável. [carga: auto — consultar quando a demanda tocar a área.]

Formato: `- AAAA-MM-DD | <no-de-origem> | <decisão em 1 frase>`

- 2026-08-24 | exemplo-login | Sessão via cookie httpOnly, não localStorage.

<!-- Regras (skill memory/validate):
1. Só entra decisão que segue VALENDO para demandas futuras — histórico puro
   fica no nó arquivado.
2. Decisão superada NUNCA é apagada: anexar à linha
   `[invalidado-em: AAAA-MM-DD] [substituido-por: <ref>]`.
3. Consulta: `bash "<raiz do plugin>/hooks/memory-query" search --source decisions --term "<termo>"`.
   Exclui invalidados e limita a resposta; fallback só com CLI ausente (skill memory). -->
