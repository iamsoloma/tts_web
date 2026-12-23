const generationColumns = [
  { key: "model_name", title: "Модель" },
  { key: "status", title: "Статус" },
  { key: "audio_duration_seconds", title: "Длительность, сек." },
  { key: "inference_seconds", title: "Время генерации, сек." },
  { key: "gpu_model", title: "Видеокарта" },
  { key: "gpu_peak_memory_allocated_bytes", title: "Память GPU, ГБ" },
  { key: "audio_object_key", title: "Аудиофайл" },
  { key: "error", title: "Ошибка" },
  { key: "rank", title: "Место" },
];

const formatGpuMemory = (bytes) => {
  if (bytes === null || bytes === undefined || bytes === "") {
    return "—";
  }

  const number = Number(bytes);

  if (!Number.isFinite(number)) {
    return "—";
  }

  return (number / 1024 / 1024 / 1024).toFixed(2);
};

const getGenerationValue = (generation, key, rank) => {
  if (key === "rank") {
    return rank ?? "—";
  }

  if (key === "model_name") {
    return generation.model_name ?? "—";
  }

  if (key === "gpu_peak_memory_allocated_bytes") {
    return formatGpuMemory(generation[key]);
  }

  return generation[key] ?? "—";
};

const GenerationRequestRow = ({
  request,
  generations,
  requestColumns,
  isLoading,
  selectedGenerationId,
  ranksByGeneration,
  onSelectGeneration,
}) => (
  <>
    <tr>
      {requestColumns.map((column) => (
        <td key={column.key}>{request[column.key] ?? "—"}</td>
      ))}
    </tr>
    <tr className="generation-subrows">
      <td colSpan={requestColumns.length}>
        {isLoading ? (
          <span>Загрузка генераций…</span>
        ) : generations.length ? (
          <table className="generation-subtable">
            <thead>
              <tr>
                {generationColumns.map((column) => (
                  <th key={column.key}>{column.title}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {generations.map((generation) => {
                const isSelected = generation.id === selectedGenerationId;

                return (
                  <tr
                    key={generation.id}
                    className={`generation-selectable${isSelected ? " selected" : ""}`}
                    aria-selected={isSelected}
                    tabIndex={0}
                    onClick={() => onSelectGeneration(generation)}
                    onKeyDown={(event) => {
                      if (event.key === "Enter" || event.key === " ") {
                        event.preventDefault();
                        onSelectGeneration(generation);
                      }
                    }}
                  >
                    {generationColumns.map((column) => (
                      <td key={column.key}>
                        {getGenerationValue(generation, column.key, ranksByGeneration[generation.id])}
                      </td>
                    ))}
                  </tr>
                );
              })}
            </tbody>
          </table>
        ) : (
          <span>Генераций пока нет</span>
        )}
      </td>
    </tr>
  </>
);

export default GenerationRequestRow;
