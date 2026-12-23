const generationColumns = [
  { key: "model_id", title: "Модель" },
  { key: "status", title: "Статус" },
  { key: "audio_duration_seconds", title: "Длительность, сек." },
  { key: "inference_seconds", title: "Время генерации, сек." },
  { key: "audio_object_key", title: "Аудиофайл" },
  { key: "error", title: "Ошибка" },
];

const GenerationRequestRow = ({ request, generations, requestColumns, isLoading }) => (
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
              {generations.map((generation) => (
                <tr key={generation.id}>
                  {generationColumns.map((column) => (
                    <td key={column.key}>{generation[column.key] ?? "—"}</td>
                  ))}
                </tr>
              ))}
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
