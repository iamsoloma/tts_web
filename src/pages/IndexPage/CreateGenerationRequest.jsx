import { useEffect, useState } from "react";

import Button from "../../components/Button/Button.jsx";
import Label from "../../components/Label/Label.jsx";
import Modal from "../../components/Modal/Modal.jsx";
import { addGenerationRequest, validateGenerationRequestData } from "../../utils/api/generationRequests.js";
import { addVoice, getVoices, updateVoice, validateVoiceData } from "../../utils/api/voices.js";

const emptyRequest = { text: "", status: "processing" };
const emptyVoice = () => ({
  original_filename: "",
  audio_object_key: "",
  transcript: "",
  created_at: new Date().toISOString().slice(0, 10),
});

const voiceToForm = (voice) => ({ ...voice, created_at: new Date(voice.created_at).toISOString().slice(0, 10) });

const CreateGenerationRequest = ({ onClose, onCreated }) => {
  const [voices, setVoices] = useState([]);
  const [selectedVoiceId, setSelectedVoiceId] = useState(null);
  const [editingVoiceId, setEditingVoiceId] = useState(null);
  const [voiceForm, setVoiceForm] = useState(emptyVoice);
  const [voiceErrors, setVoiceErrors] = useState({});
  const [voiceListError, setVoiceListError] = useState("");
  const [voiceSaveError, setVoiceSaveError] = useState("");
  const [isLoadingVoices, setIsLoadingVoices] = useState(true);
  const [isSavingVoice, setIsSavingVoice] = useState(false);
  const [request, setRequest] = useState(emptyRequest);
  const [requestErrors, setRequestErrors] = useState({});
  const [requestError, setRequestError] = useState("");
  const [isSavingRequest, setIsSavingRequest] = useState(false);

  useEffect(() => {
    let active = true;

    getVoices({ amount: 1000, sort: { field: "id", direction: "desc" } })
      .then(({ items }) => {
        if (active) {
          setVoices(items);
          setIsLoadingVoices(false);
        }
      })
      .catch((error) => {
        if (active) {
          setVoiceListError(error instanceof Error ? error.message : String(error));
          setIsLoadingVoices(false);
        }
      });

    return () => {
      active = false;
    };
  }, []);

  const setRequestVoice = (voiceId) => {
    setSelectedVoiceId(voiceId);
    setRequestErrors((prev) => Object.fromEntries(Object.entries(prev).filter(([field]) => field !== "voice_id")));
  };

  const startNewVoice = () => {
    setRequestVoice(null);
    setEditingVoiceId(null);
    setVoiceForm(emptyVoice());
    setVoiceErrors({});
    setVoiceSaveError("");
  };

  const selectVoice = (voice) => {
    setRequestVoice(voice.id);
    setEditingVoiceId(voice.id);
    setVoiceForm(voiceToForm(voice));
    setVoiceErrors({});
    setVoiceSaveError("");
  };

  const setVoiceField = (field) => (event) => {
    setVoiceForm((prev) => ({ ...prev, [field]: event.target.value }));
  };

  const saveVoice = async () => {
    const updatedVoice = {
      ...voiceForm,
      original_filename: voiceForm.original_filename.trim(),
      audio_object_key: voiceForm.audio_object_key.trim(),
      transcript: voiceForm.transcript.trim(),
    };
    const validation = validateVoiceData(updatedVoice);

    if (Object.keys(validation).length) {
      setVoiceErrors(validation);
      return;
    }

    setVoiceErrors({});
    setVoiceSaveError("");
    setIsSavingVoice(true);

    try {
      if (editingVoiceId === null) {
        const createdVoice = await addVoice(updatedVoice);
        setVoices((prev) => [createdVoice, ...prev]);
        setRequestVoice(createdVoice.id);
        setEditingVoiceId(createdVoice.id);
        setVoiceForm(voiceToForm(createdVoice));
      } else {
        await updateVoice(editingVoiceId, updatedVoice);
        const savedVoice = { ...updatedVoice, id: editingVoiceId };
        setVoices((prev) => prev.map((voice) => (voice.id === editingVoiceId ? savedVoice : voice)));
        setRequestVoice(editingVoiceId);
        setVoiceForm(voiceToForm(savedVoice));
      }

      setVoiceListError("");
    } catch (error) {
      setVoiceSaveError(error instanceof Error ? error.message : String(error));
    } finally {
      setIsSavingVoice(false);
    }
  };

  const saveRequest = async () => {
    const newRequest = {
      ...request,
      voice_id: Number(selectedVoiceId),
      reference_text: selectedVoice?.transcript ?? "",
    };
    const validation = validateGenerationRequestData(newRequest);

    if (Object.keys(validation).length) {
      setRequestErrors(validation);
      return;
    }

    setRequestErrors({});
    setRequestError("");
    setIsSavingRequest(true);

    try {
      await addGenerationRequest(newRequest);
      onCreated();
      onClose();
    } catch (error) {
      setRequestError(error instanceof Error ? error.message : String(error));
    } finally {
      setIsSavingRequest(false);
    }
  };

  const selectedVoice = voices.find((voice) => voice.id === selectedVoiceId);

  return (
    <Modal title="Создание генерации" onClose={onClose} className="generation-modal">
      <div className="generation-form-layout">
        <div className="voice-workspace">
          <section className="generation-panel voice-editor-panel">
            <div className="generation-panel-heading">
              <h4>{editingVoiceId === null ? "Создать голос" : "Редактировать голос"}</h4>
              <Button type="secondary" onClick={startNewVoice} disabled={isSavingVoice}>
                Новый
              </Button>
            </div>

            <Label htmlFor="voice-filename" text="Имя файла" errorText={voiceErrors.original_filename?.join(" ")} />
            <input
              id="voice-filename"
              value={voiceForm.original_filename}
              onChange={setVoiceField("original_filename")}
            />

            <Label htmlFor="voice-object-key" text="Ключ аудио" errorText={voiceErrors.audio_object_key?.join(" ")} />
            <input
              id="voice-object-key"
              value={voiceForm.audio_object_key}
              onChange={setVoiceField("audio_object_key")}
            />

            <Label htmlFor="voice-transcript" text="Транскрипт" errorText={voiceErrors.transcript?.join(" ")} />
            <textarea
              id="voice-transcript"
              rows="6"
              value={voiceForm.transcript}
              onChange={setVoiceField("transcript")}
            />

            <Label htmlFor="voice-created-at" text="Дата создания" errorText={voiceErrors.created_at?.join(" ")} />
            <input
              id="voice-created-at"
              type="date"
              value={voiceForm.created_at}
              onChange={setVoiceField("created_at")}
            />

            {voiceSaveError && <p className="save-error">{voiceSaveError}</p>}
            <div className="voice-editor-actions">
              <Button type="success" onClick={saveVoice} disabled={isSavingVoice || isLoadingVoices}>
                {isSavingVoice ? "Сохраняется..." : editingVoiceId === null ? "Создать голос" : "Сохранить голос"}
              </Button>
            </div>
          </section>

          <section className="generation-panel voice-list-panel">
            <h4>Мои голоса</h4>
            {isLoadingVoices && <p>Загрузка голосов...</p>}
            {voiceListError && <p className="save-error">{voiceListError}</p>}
            {!isLoadingVoices && !voiceListError && voices.length === 0 && <p>Пока нет голосов.</p>}
            <div className="voice-list">
              {voices.map((voice) => (
                <button
                  key={voice.id}
                  type="button"
                  className={`voice-list-item${voice.id === selectedVoiceId ? " selected" : ""}`}
                  onClick={() => selectVoice(voice)}
                >
                  {voice.original_filename}
                </button>
              ))}
            </div>
          </section>
        </div>

        <section className="generation-panel request-panel">
          <h4>Запрос на генерацию</h4>
          <div className="selected-voice-summary">
            <strong>Голос:</strong> {selectedVoice?.original_filename ?? "Не выбран"}
          </div>
          {requestErrors.voice_id && <p className="save-error">{requestErrors.voice_id.join(" ")}</p>}

          <Label htmlFor="generation-text" text="Текст для озвучивания" errorText={requestErrors.text?.join(" ")} />
          <textarea
            id="generation-text"
            rows="10"
            value={request.text}
            onChange={(event) => setRequest((prev) => ({ ...prev, text: event.target.value }))}
          />

          <Label
            htmlFor="generation-reference-text"
            text="Эталонный текст (транскрипт голоса)"
            errorText={requestErrors.reference_text?.join(" ")}
          />
          <textarea
            id="generation-reference-text"
            rows="10"
            value={selectedVoice?.transcript ?? ""}
            readOnly
            placeholder="Выберите голос с заполненным транскриптом"
          />

          {requestError && <p className="save-error">{requestError}</p>}
          <div className="request-form-actions">
            <Button type="secondary" onClick={onClose} disabled={isSavingRequest}>
              Отмена
            </Button>
            <Button
              type="success"
              onClick={saveRequest}
              disabled={isSavingRequest || isLoadingVoices || !selectedVoiceId}
            >
              {isSavingRequest ? "Создаётся..." : "Создать генерацию"}
            </Button>
          </div>
        </section>
      </div>
    </Modal>
  );
};

export default CreateGenerationRequest;
