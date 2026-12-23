import "../../components/EditPanel/styles.css";
import "../../components/SelectTable/styles.css";
import "./styles.css";

import { useEffect, useState } from "react";

import Button from "../../components/Button/Button.jsx";
import Card from "../../components/Card/Card.jsx";
import PageLayout from "../../components/PageLayout/PageLayout.jsx";
import { getAllGenerationRanks, setGenerationRank } from "../../utils/api/generationRanks.js";
import { getGenerationRequests } from "../../utils/api/generationRequests.js";
import { getAllGenerations, getGenerationsForRequests, getModels } from "../../utils/api/generations.js";
import CreateGenerationRequest from "./CreateGenerationRequest.jsx";
import GenerationRequestRow from "./GenerationRequestRow.jsx";

const pageSizes = [10, 20, 50];
const requestStatuses = [
  { value: "processing", title: "В обработке" },
  { value: "completed", title: "Завершён" },
  { value: "failed", title: "Ошибка" },
];
const generationStatuses = [
  { value: "queued", title: "В очереди" },
  { value: "running", title: "Выполняется" },
  { value: "completed", title: "Завершена" },
  { value: "failed", title: "Ошибка" },
];
const emptyStatusFilters = { requestStatus: "", generationStatus: "" };

const columns = [
  { key: "voice_id", title: "Голос" },
  { key: "text", title: "Текст" },
  { key: "reference_text", title: "Эталонный текст" },
  { key: "status", title: "Статус" },
  { key: "created_at", title: "Создан" },
  { key: "finished_at", title: "Завершён" },
];

const calculateModelRatings = (models, generations, generationRanks) => {
  const generationCountByRequest = new Map();
  const rankByGeneration = new Map(
    generationRanks.map((generationRank) => [String(generationRank.generation_id), Number(generationRank.rank)]),
  );
  const ratingByModel = new Map();

  generations.forEach((generation) => {
    const requestId = String(generation.request_id);
    generationCountByRequest.set(requestId, (generationCountByRequest.get(requestId) ?? 0) + 1);
  });

  generations.forEach((generation) => {
    const rank = rankByGeneration.get(String(generation.id));
    const requestGenerationCount = generationCountByRequest.get(String(generation.request_id)) ?? 0;
    const inferenceSeconds = Number(generation.inference_seconds);
    const audioDurationSeconds = Number(generation.audio_duration_seconds);
    const rtf = inferenceSeconds / audioDurationSeconds;

    if (
      rank === undefined ||
      requestGenerationCount === 0 ||
      !Number.isFinite(rtf) ||
      rtf <= 0 ||
      !Number.isFinite(inferenceSeconds) ||
      !Number.isFinite(audioDurationSeconds) ||
      rank < 1 ||
      rank > requestGenerationCount
    ) {
      return;
    }

    const normalizedScore =
      requestGenerationCount === 1 ? 1 : (requestGenerationCount - rank) / (requestGenerationCount - 1);
    const modelRating = ratingByModel.get(generation.model_id) ?? { total: 0, count: 0 };
    modelRating.total += normalizedScore / rtf;
    modelRating.count += 1;
    ratingByModel.set(generation.model_id, modelRating);
  });

  return models
    .map((model) => {
      const rating = ratingByModel.get(model.id);

      return { ...model, score: rating ? rating.total / rating.count : null, ratedGenerations: rating?.count ?? 0 };
    })
    .sort((left, right) => {
      if (left.score === null) {
        return right.score === null ? left.name.localeCompare(right.name) : 1;
      }

      return right.score === null ? -1 : right.score - left.score;
    });
};

const IndexPage = () => {
  const [page, setPage] = useState(1);
  const [amount, setAmount] = useState(pageSizes[0]);
  const [sort, setSort] = useState({ field: "id", direction: "asc" });
  const [loadedResult, setLoadedResult] = useState(null);
  const [loadError, setLoadError] = useState(null);
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [refreshKey, setRefreshKey] = useState(0);
  const [analyticsResult, setAnalyticsResult] = useState(null);
  const [analyticsError, setAnalyticsError] = useState(null);
  const [selectedGeneration, setSelectedGeneration] = useState(null);
  const [selectedRank, setSelectedRank] = useState("");
  const [isSavingRank, setIsSavingRank] = useState(false);
  const [rankSaveError, setRankSaveError] = useState("");
  const [draftStatusFilters, setDraftStatusFilters] = useState(emptyStatusFilters);
  const [statusFilters, setStatusFilters] = useState(emptyStatusFilters);
  const queryKey = [
    page,
    amount,
    sort.field,
    sort.direction,
    statusFilters.requestStatus,
    statusFilters.generationStatus,
    refreshKey,
  ].join(":");

  useEffect(() => {
    let active = true;

    const loadRequestsAndGenerations = async () => {
      try {
        const data = await getGenerationRequests({
          page,
          amount,
          sort,
          filters: { status: statusFilters.requestStatus },
        });

        if (!active) {
          return;
        }

        const generations = await getGenerationsForRequests(
          data.items.map((request) => request.id),
          { status: statusFilters.generationStatus },
        );

        if (active) {
          const generationsByRequest = generations.reduce((byRequest, generation) => {
            (byRequest[generation.request_id] ??= []).push(generation);
            return byRequest;
          }, {});
          setLoadedResult({ key: queryKey, requestList: data, generationsByRequest });
        }
      } catch (error) {
        if (active) {
          setLoadError({ key: queryKey, message: error instanceof Error ? error.message : String(error) });
        }
      }
    };

    void loadRequestsAndGenerations();

    return () => {
      active = false;
    };
  }, [page, amount, sort, statusFilters, queryKey]);

  useEffect(() => {
    let active = true;

    const loadRatingData = async () => {
      try {
        const [generations, generationRanks, models] = await Promise.all([
          getAllGenerations(),
          getAllGenerationRanks(),
          getModels(),
        ]);

        if (active) {
          setAnalyticsResult({ key: refreshKey, generations, generationRanks, models });
          setAnalyticsError(null);
        }
      } catch (error) {
        if (active) {
          setAnalyticsError({ key: refreshKey, message: error instanceof Error ? error.message : String(error) });
        }
      }
    };

    void loadRatingData();

    return () => {
      active = false;
    };
  }, [refreshKey]);

  const currentResult = loadedResult?.key === queryKey ? loadedResult : null;
  const currentError = loadError?.key === queryKey ? loadError.message : "";
  const isLoading = !currentResult && !currentError;
  const requestList = currentResult?.requestList ?? { items: [], total: 0 };
  const generationsByRequest = currentResult?.generationsByRequest ?? {};
  const currentAnalytics = analyticsResult?.key === refreshKey ? analyticsResult : null;
  const currentAnalyticsError = analyticsError?.key === refreshKey ? analyticsError.message : "";
  const ranksByGeneration = Object.fromEntries(
    (currentAnalytics?.generationRanks ?? []).map((generationRank) => [
      generationRank.generation_id,
      generationRank.rank,
    ]),
  );
  const modelRatings = currentAnalytics
    ? calculateModelRatings(currentAnalytics.models, currentAnalytics.generations, currentAnalytics.generationRanks)
    : [];
  const selectedGenerationRank = currentAnalytics?.generationRanks.find(
    (generationRank) => String(generationRank.generation_id) === String(selectedGeneration?.id),
  );
  const displayedRank = selectedRank || (selectedGenerationRank?.rank ? String(selectedGenerationRank.rank) : "");
  const pages = Math.max(1, Math.ceil(requestList.total / amount));
  const pageNumbers = Array.from({ length: pages }, (_, i) => i + 1);

  const selectGeneration = (generation, generationCount) => {
    setSelectedGeneration({ ...generation, generationCount });
    const currentRank = currentAnalytics?.generationRanks.find(
      (generationRank) => String(generationRank.generation_id) === String(generation.id),
    )?.rank;
    setSelectedRank(currentRank ? String(currentRank) : "");
    setRankSaveError("");
  };

  const saveGenerationRank = async () => {
    if (!selectedGeneration || !selectedRank) {
      return;
    }

    setIsSavingRank(true);
    setRankSaveError("");

    try {
      await setGenerationRank(selectedGeneration.request_id, selectedGeneration.id, Number(selectedRank));
      setRefreshKey((prev) => prev + 1);
    } catch (error) {
      setRankSaveError(error instanceof Error ? error.message : String(error));
    } finally {
      setIsSavingRank(false);
    }
  };

  const toggleSort = (field) => {
    setSort((prev) => ({ field, direction: prev.field === field && prev.direction === "asc" ? "desc" : "asc" }));
    setPage(1);
  };

  const setStatusFilter = (field) => (event) => {
    setDraftStatusFilters((prev) => ({ ...prev, [field]: event.target.value }));
  };

  return (
    <>
      <PageLayout title="Озвучка текста">
        <div className="main-table">
          <Card>
            <div className="table-title">
              <h3>Список ваших генераций</h3>
              <Button type="success" onClick={() => setIsCreateOpen(true)}>
                Создать генерацию
              </Button>
            </div>
            <div className="table-filters">
              <div className="table-inputs">
                <select
                  aria-label="Статус запроса"
                  value={draftStatusFilters.requestStatus}
                  onChange={setStatusFilter("requestStatus")}
                >
                  <option value="">Все статусы запросов</option>
                  {requestStatuses.map((status) => (
                    <option key={status.value} value={status.value}>
                      {status.title}
                    </option>
                  ))}
                </select>
                <select
                  aria-label="Статус генерации"
                  value={draftStatusFilters.generationStatus}
                  onChange={setStatusFilter("generationStatus")}
                >
                  <option value="">Все статусы генераций</option>
                  {generationStatuses.map((status) => (
                    <option key={status.value} value={status.value}>
                      {status.title}
                    </option>
                  ))}
                </select>
              </div>
              <Button
                type="secondary"
                onClick={() => {
                  setStatusFilters(draftStatusFilters);
                  setPage(1);
                }}
              >
                Применить фильтры
              </Button>
            </div>
            {currentError && <p className="load-error">{currentError}</p>}
            <table className="item-table">
              <thead>
                <tr>
                  {columns.map((col) => (
                    <th key={col.key} className="sortable" onClick={() => toggleSort(col.key)}>
                      {col.title} {sort.field === col.key && (sort.direction === "asc" ? "↑" : "↓")}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {requestList.items.map((request) => (
                  <GenerationRequestRow
                    key={request.id}
                    request={request}
                    generations={generationsByRequest[request.id] ?? []}
                    requestColumns={columns}
                    isLoading={isLoading}
                    selectedGenerationId={selectedGeneration?.id}
                    ranksByGeneration={ranksByGeneration}
                    onSelectGeneration={(generation) =>
                      selectGeneration(generation, generationsByRequest[request.id]?.length ?? 0)
                    }
                  />
                ))}
              </tbody>
            </table>
            <div className="table-footer">
              <select
                value={amount}
                onChange={(e) => {
                  setAmount(Number(e.target.value));
                  setPage(1);
                }}
              >
                {pageSizes.map((size) => (
                  <option key={size} value={size}>
                    {size}
                  </option>
                ))}
              </select>
              <Button type="secondary" disabled={page === 1} onClick={() => setPage(page - 1)}>
                ‹
              </Button>
              {pageNumbers.map((n) => (
                <Button key={n} type={n === page ? "primary" : "secondary"} onClick={() => setPage(n)}>
                  {n}
                </Button>
              ))}
              <Button type="secondary" disabled={page === pages} onClick={() => setPage(page + 1)}>
                ›
              </Button>
            </div>
          </Card>
        </div>
        <aside className="rating-sidebar">
          <Card>
            <h3>Оценка генерации</h3>
            {selectedGeneration ? (
              <>
                <p className="selected-generation-summary">
                  {selectedGeneration.model_name ?? "Модель"} · запрос №{selectedGeneration.request_id}
                </p>
                <label className="generation-rank-field">
                  Место среди генераций запроса
                  <select
                    value={displayedRank}
                    onChange={(event) => setSelectedRank(event.target.value)}
                    disabled={isSavingRank}
                  >
                    <option value="">Выберите место</option>
                    {Array.from({ length: selectedGeneration.generationCount }, (_, index) => index + 1).map((rank) => (
                      <option key={rank} value={rank}>
                        {rank}
                      </option>
                    ))}
                  </select>
                </label>
                <p className="rating-hint">
                  1 — лучшее место, последнее — 0 баллов; занятое место поменяется с другой генерацией местами. Если
                  генерация одна, её балл равен 1. Нормированный балл делится на RTF (время инференса / длительность
                  аудио).
                </p>
                {rankSaveError && <p className="load-error">{rankSaveError}</p>}
                <div className="rating-actions">
                  <Button
                    type="primary"
                    disabled={
                      !selectedRank || isSavingRank || Number(selectedRank) === Number(selectedGenerationRank?.rank)
                    }
                    onClick={saveGenerationRank}
                  >
                    {isSavingRank ? "Сохранение…" : "Сохранить оценку"}
                  </Button>
                </div>
              </>
            ) : (
              <p className="rating-hint">Нажмите на генерацию в списке слева, чтобы выставить ей место.</p>
            )}
          </Card>
          <Card>
            <h3>Рейтинг моделей</h3>
            {currentAnalyticsError ? (
              <p className="load-error">{currentAnalyticsError}</p>
            ) : currentAnalytics ? (
              <table className="model-ratings-table">
                <thead>
                  <tr>
                    <th>Модель</th>
                    <th>Средний балл / RTF</th>
                    <th>Оценок</th>
                  </tr>
                </thead>
                <tbody>
                  {modelRatings.map((model) => (
                    <tr key={model.id}>
                      <td>{model.name}</td>
                      <td>{model.score === null ? "—" : model.score.toFixed(3)}</td>
                      <td>{model.ratedGenerations}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            ) : (
              <p>Загрузка рейтинга…</p>
            )}
          </Card>
        </aside>
      </PageLayout>
      {isCreateOpen && (
        <CreateGenerationRequest
          onClose={() => setIsCreateOpen(false)}
          onCreated={() => {
            setPage(1);
            setSort({ field: "id", direction: "desc" });
            setRefreshKey((prev) => prev + 1);
          }}
        />
      )}
    </>
  );
};

export default IndexPage;
