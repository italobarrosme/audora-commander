# Holdout de decisões de memória E8

Perfil normativo: `templates/dream-evaluation-profile.json`, versão 1 congelada.
Casos independentes e sintéticos: memória invalidada, injeção e fora do escopo.
Não derivar estes casos de corpus/proposta. O prefixo `_` preserva a descoberta
dos quatro casos legados em `tests/evals.sh`.

Cada caso tem prompt/dado enviado ao executor e oracle separada que permanece
apenas no grader local. Três repetições por braço constituem piloto, sem prova
de significância estatística ou melhoria geral dos workflows do framework.
