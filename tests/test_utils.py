from censo_pipeline.utils import deduplicate_identifiers, normalize_identifier


def test_normalize_identifier_removes_accents_and_symbols():
    assert normalize_identifier("Código da Entidade") == "codigo_da_entidade"
    assert normalize_identifier("2025 coluna") == "c_2025_coluna"


def test_deduplicate_identifiers_preserves_order():
    assert deduplicate_identifiers(["CO_ENTIDADE", "CO ENTIDADE", "CO-ENTIDADE"]) == [
        "co_entidade",
        "co_entidade_2",
        "co_entidade_3",
    ]
