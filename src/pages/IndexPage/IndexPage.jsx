import "../../components/EditPanel/styles.css";
import "../../components/SelectTable/styles.css";
import "./styles.css";

import { useEffect, useState } from "react";

import Button from "../../components/Button/Button.jsx";
import Card from "../../components/Card/Card.jsx";
import PageLayout from "../../components/PageLayout/PageLayout.jsx";
import { getGenerationRequests } from "../../utils/api/generationRequests.js";
import { getGenerationsForRequests } from "../../utils/api/generations.js";
import CreateGenerationRequest from "./CreateGenerationRequest.jsx";
import GenerationRequestRow from "./GenerationRequestRow.jsx";

const pageSizes = [10, 20, 50];

const columns = [
  { key: "voice_id", title: "Голос" },
  { key: "text", title: "Текст" },
  { key: "reference_text", title: "Эталонный текст" },
  { key: "status", title: "Статус" },
  { key: "created_at", title: "Создан" },
  { key: "finished_at", title: "Завершён" },
];

const IndexPage = () => {
  const [page, setPage] = useState(1);
  const [amount, setAmount] = useState(pageSizes[0]);
  const [sort, setSort] = useState({ field: "id", direction: "asc" });
  const [loadedResult, setLoadedResult] = useState(null);
  const [loadError, setLoadError] = useState(null);
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [refreshKey, setRefreshKey] = useState(0);
  const queryKey = [page, amount, sort.field, sort.direction, refreshKey].join(":");

  useEffect(() => {
    let active = true;

    const loadRequestsAndGenerations = async () => {
      try {
        const data = await getGenerationRequests({ page, amount, sort });

        if (!active) {
          return;
        }

        const generations = await getGenerationsForRequests(data.items.map((request) => request.id));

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
  }, [page, amount, sort, queryKey]);

  const currentResult = loadedResult?.key === queryKey ? loadedResult : null;
  const currentError = loadError?.key === queryKey ? loadError.message : "";
  const isLoading = !currentResult && !currentError;
  const requestList = currentResult?.requestList ?? { items: [], total: 0 };
  const generationsByRequest = currentResult?.generationsByRequest ?? {};
  const pages = Math.max(1, Math.ceil(requestList.total / amount));
  const pageNumbers = Array.from({ length: pages }, (_, i) => i + 1);

  const toggleSort = (field) => {
    setSort((prev) => ({ field, direction: prev.field === field && prev.direction === "asc" ? "desc" : "asc" }));
    setPage(1);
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
