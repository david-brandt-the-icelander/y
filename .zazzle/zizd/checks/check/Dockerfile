# The `check` step of y's `checks` pipeline: the zspace (`.zazzcat-com/zspace.json`) against the standard's schema and integrity rules (AGENTS.md).
# Python and the checker's packages are pinned.
FROM python:3.13.9-slim
RUN pip install --no-cache-dir jsonschema==4.26.0 referencing==0.37.0
COPY run.sh /run.sh
CMD ["bash", "/run.sh"]
