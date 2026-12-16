<script setup>
/* eslint-disable no-use-before-define */
import { computed, ref } from 'vue';

const props = defineProps({
  componentData: {
    type: Object,
    default: () => ({}),
  },
});

const data = props.componentData || {};
const nodeTypes = ref(data.node_types || []);
const typeMap = computed(() =>
  Object.fromEntries(nodeTypes.value.map(item => [item.type, item]))
);

const name = ref(data.name || 'Nuevo workflow');
const description = ref(data.description || '');
const enabled = ref(Boolean(data.enabled));
const definition = ref(
  JSON.parse(
    JSON.stringify(
      data.definition || {
        nodes: [],
        edges: [],
      }
    )
  )
);

const workflowId = ref(data.workflow_id || null);
const saveUrl = ref(data.save_url || '');
const testUrl = ref(data.test_url || '');
const runsUrl = ref(data.runs_url || '');
const indexUrl = ref(data.index_url || '');

const selectedNodeId = ref(null);
const selectedEdgeId = ref(null);
const pendingConnection = ref(null);
const dragState = ref(null);
const saving = ref(false);
const testing = ref(false);
const message = ref('');
const errorMessage = ref('');
const testConversationId = ref('');
const lastRun = ref(null);
const nodeSearch = ref('');

const NODE_WIDTH = 250;

const snapshotOf = () =>
  JSON.stringify({
    name: name.value,
    description: description.value,
    enabled: enabled.value,
    definition: definition.value,
  });
const savedSnapshot = ref(snapshotOf());
const hasChanges = computed(() => snapshotOf() !== savedSnapshot.value);

const nodes = computed(() => definition.value.nodes || []);
const edges = computed(() => definition.value.edges || []);

const selectedNode = computed(() =>
  nodes.value.find(node => node.id === selectedNodeId.value)
);
const selectedNodeMeta = computed(() =>
  selectedNode.value ? typeMap.value[selectedNode.value.type] : null
);

const groupedTypes = computed(() => ({
  triggers: nodeTypes.value.filter(item => item.category === 'trigger'),
  actions: nodeTypes.value.filter(item => item.category === 'action'),
}));
const filteredGroupedTypes = computed(() => {
  const query = nodeSearch.value.trim().toLowerCase();
  const matches = item =>
    !query || `${item.label} ${item.type}`.toLowerCase().includes(query);
  return {
    triggers: groupedTypes.value.triggers.filter(matches),
    actions: groupedTypes.value.actions.filter(matches),
  };
});

const canvasSize = computed(() => {
  const maxX = Math.max(
    1200,
    ...nodes.value.map(node => node.position.x + NODE_WIDTH + 120)
  );
  const maxY = Math.max(600, ...nodes.value.map(node => node.position.y + 220));
  return { width: maxX, height: maxY };
});

const parsedEdges = computed(() =>
  edges.value
    .map(edge => {
      const source = nodes.value.find(node => node.id === edge.source);
      const target = nodes.value.find(node => node.id === edge.target);
      if (!source || !target) return null;
      const start = outputPoint(source, edge.sourceHandle || 'default');
      const end = inputPoint(target);
      const delta = Math.max(60, Math.abs(end.x - start.x) / 2);
      return {
        ...edge,
        path: `M ${start.x} ${start.y} C ${start.x + delta} ${start.y}, ${end.x - delta} ${end.y}, ${end.x} ${end.y}`,
      };
    })
    .filter(Boolean)
);

const pendingPath = computed(() => {
  if (!pendingConnection.value) return '';
  const source = nodes.value.find(
    node => node.id === pendingConnection.value.nodeId
  );
  if (!source) return '';
  const start = outputPoint(source, pendingConnection.value.handle);
  return `M ${start.x} ${start.y} C ${start.x + 60} ${start.y}, ${start.x + 60} ${start.y + 60}, ${start.x + 110} ${start.y + 60}`;
});

const outputPoint = (node, handle) => {
  const baseY = node.position.y + 32;
  if (handle === 'true')
    return { x: node.position.x + NODE_WIDTH, y: baseY - 9 };
  if (handle === 'false')
    return { x: node.position.x + NODE_WIDTH, y: baseY + 11 };
  return { x: node.position.x + NODE_WIDTH, y: baseY };
};

const inputPoint = node => ({
  x: node.position.x,
  y: node.position.y + 32,
});

const fieldDefault = field => {
  if (field.type === 'boolean') return Boolean(field.default);
  if (field.type === 'number')
    return field.default === '' ? '' : Number(field.default);
  return field.default ?? '';
};

const nextNodeName = () => {
  const label = typeMap.value[selectedAddType.value]?.label || 'Nodo';
  const count =
    nodes.value.filter(node => node.type === selectedAddType.value).length + 1;
  return count === 1 ? label : `${label} ${count}`;
};

const selectedAddType = ref('');

const addNode = type => {
  selectedAddType.value = type;
  const meta = typeMap.value[type];
  if (!meta) return;
  const id = `${type.split('.')[1]}-${Date.now().toString(36)}`;
  const config = {};
  (meta.fields || []).forEach(field => {
    config[field.key] = fieldDefault(field);
  });
  const index = nodes.value.length;
  definition.value.nodes.push({
    id,
    type,
    name: nextNodeName(),
    config,
    position: {
      x: 60 + (index % 3) * 320,
      y: 60 + Math.floor(index / 3) * 190,
    },
  });
  selectedNodeId.value = id;
  selectedEdgeId.value = null;
};

const selectNode = id => {
  selectedNodeId.value = id;
  selectedEdgeId.value = null;
};

const removeNode = id => {
  definition.value.nodes = nodes.value.filter(node => node.id !== id);
  definition.value.edges = edges.value.filter(
    edge => edge.source !== id && edge.target !== id
  );
  if (selectedNodeId.value === id) selectedNodeId.value = null;
};

const removeEdge = id => {
  definition.value.edges = edges.value.filter(edge => edge.id !== id);
  if (selectedEdgeId.value === id) selectedEdgeId.value = null;
};

const startConnection = (nodeId, handle, event) => {
  event.stopPropagation();
  pendingConnection.value = { nodeId, handle };
  selectedEdgeId.value = null;
};

const finishConnection = (targetNodeId, event) => {
  event.stopPropagation();
  const pending = pendingConnection.value;
  pendingConnection.value = null;
  if (!pending || pending.nodeId === targetNodeId) return;
  const exists = edges.value.some(
    edge =>
      edge.source === pending.nodeId &&
      edge.target === targetNodeId &&
      (edge.sourceHandle || 'default') === pending.handle
  );
  if (exists) return;
  const edge = {
    id: `edge-${Date.now().toString(36)}`,
    source: pending.nodeId,
    sourceHandle: pending.handle,
    target: targetNodeId,
    targetHandle: 'input',
  };
  definition.value.edges.push(edge);
  selectedEdgeId.value = edge.id;
};

const startDrag = (node, event) => {
  if (event.button !== 0 || event.target.closest('[data-handle]')) return;
  selectNode(node.id);
  dragState.value = {
    node,
    startX: event.clientX,
    startY: event.clientY,
    originX: node.position.x,
    originY: node.position.y,
  };
  window.addEventListener('pointermove', onDragMove);
  window.addEventListener('pointerup', stopDrag);
};

const onDragMove = event => {
  const drag = dragState.value;
  if (!drag) return;
  drag.node.position.x = Math.max(
    0,
    drag.originX + (event.clientX - drag.startX)
  );
  drag.node.position.y = Math.max(
    0,
    drag.originY + (event.clientY - drag.startY)
  );
};

const stopDrag = () => {
  dragState.value = null;
  window.removeEventListener('pointermove', onDragMove);
  window.removeEventListener('pointerup', stopDrag);
};

const outputHandles = node => {
  const meta = typeMap.value[node.type];
  return meta?.outputs || ['default'];
};

const handleLabel = handle => {
  if (handle === 'true') return 'Sí';
  if (handle === 'false') return 'No';
  return '';
};

const csrfToken = () =>
  document.querySelector('meta[name="csrf-token"]')?.getAttribute('content') ||
  '';

const saveWorkflow = async ({ silent = false } = {}) => {
  saving.value = true;
  errorMessage.value = '';
  if (!silent) message.value = '';
  try {
    const response = await fetch(saveUrl.value, {
      method: workflowId.value ? 'PATCH' : 'POST',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json',
        'X-CSRF-Token': csrfToken(),
      },
      credentials: 'include',
      body: JSON.stringify({
        name: name.value,
        description: description.value,
        enabled: enabled.value,
        definition: definition.value,
      }),
    });
    const body = await response.json();
    if (!response.ok) {
      errorMessage.value = (body.errors || ['No se pudo guardar']).join(', ');
      return false;
    }
    if (body.workflow) {
      saveUrl.value = body.workflow.save_url;
      testUrl.value = body.workflow.test_url;
      runsUrl.value = body.workflow.runs_url;
      workflowId.value = body.workflow.id;
      if (
        !window.location.pathname.endsWith('/edit') &&
        body.workflow.edit_url
      ) {
        window.history.replaceState({}, '', body.workflow.edit_url);
      }
    }
    savedSnapshot.value = snapshotOf();
    message.value = 'Workflow guardado';
    return true;
  } catch (error) {
    errorMessage.value = 'Error de conexión al guardar';
    return false;
  } finally {
    saving.value = false;
  }
};

const testWorkflow = async () => {
  testing.value = true;
  errorMessage.value = '';
  lastRun.value = null;
  try {
    if (!workflowId.value) {
      const saved = await saveWorkflow({ silent: true });
      if (!saved) return;
    }
    const payload = {};
    if (testConversationId.value)
      payload.conversation_id = Number(testConversationId.value);
    const response = await fetch(testUrl.value, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Accept: 'application/json',
        'X-CSRF-Token': csrfToken(),
      },
      credentials: 'include',
      body: JSON.stringify({ payload }),
    });
    const body = await response.json();
    if (!response.ok) {
      errorMessage.value =
        body.errors?.join(', ') || 'No se pudo probar el workflow';
      return;
    }
    lastRun.value = body.run;
    message.value = `Prueba ejecutada: ${body.run.status}`;
  } catch (error) {
    errorMessage.value = 'Error de conexión al probar';
  } finally {
    testing.value = false;
  }
};

const inputClass =
  'w-full rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs text-slate-800 outline-none transition placeholder:text-slate-400 focus:border-amber-400 focus:ring-2 focus:ring-amber-400/20';
</script>

<!-- eslint-disable vue/no-bare-strings-in-template, @intlify/vue-i18n/no-raw-text, vue/no-static-inline-styles -->
<template>
  <div class="min-h-full bg-slate-50/70">
    <header
      class="sticky top-0 z-20 border-b border-slate-200/80 bg-white/95 px-6 py-4 backdrop-blur"
    >
      <div class="flex flex-wrap items-center justify-between gap-4">
        <div class="flex min-w-0 items-center gap-3">
          <a
            :href="indexUrl"
            class="reset-base inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-500 transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900"
            title="Volver a los flujos"
          >
            <svg class="h-4 w-4" viewBox="0 0 20 20" fill="currentColor">
              <path
                d="M12.78 4.22a.75.75 0 0 1 0 1.06L9.06 9l3.72 3.72a.75.75 0 1 1-1.06 1.06l-4.25-4.25a.75.75 0 0 1 0-1.06l4.25-4.25a.75.75 0 0 1 1.06 0Z"
              />
            </svg>
          </a>
          <div class="min-w-0">
            <p
              class="text-[11px] font-semibold uppercase tracking-[0.18em] text-slate-400"
            >
              Constructor de flujos T8t
            </p>
            <div class="flex flex-wrap items-center gap-2">
              <h1 class="truncate text-lg font-semibold text-slate-900">
                {{ name || 'Nuevo workflow' }}
              </h1>
              <span
                class="inline-flex items-center gap-1.5 rounded-full px-2 py-0.5 text-[11px] font-semibold ring-1 ring-inset"
                :class="
                  enabled
                    ? 'bg-emerald-50 text-emerald-700 ring-emerald-600/20'
                    : 'bg-slate-100 text-slate-600 ring-slate-500/10'
                "
              >
                <span
                  class="h-1.5 w-1.5 rounded-full"
                  :class="enabled ? 'bg-emerald-500' : 'bg-slate-400'"
                />
                {{ enabled ? 'Activo' : 'Pausado' }}
              </span>
              <span
                v-if="hasChanges"
                class="inline-flex items-center gap-1.5 rounded-full bg-amber-50 px-2 py-0.5 text-[11px] font-semibold text-amber-700 ring-1 ring-inset ring-amber-600/20"
              >
                <span class="h-1.5 w-1.5 rounded-full bg-amber-500" />
                Sin guardar
              </span>
              <span v-else class="text-[11px] font-medium text-slate-400">
                v{{ data.version || 1 }}
              </span>
            </div>
          </div>
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <a
            v-if="runsUrl"
            :href="runsUrl"
            class="reset-base inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 transition hover:border-slate-300 hover:bg-slate-50"
          >
            <svg
              class="h-4 w-4 text-slate-400"
              viewBox="0 0 20 20"
              fill="currentColor"
            >
              <path
                d="M10 18a8 8 0 1 0 0-16 8 8 0 0 0 0 16Zm0-1.5a6.5 6.5 0 1 1 0-13 6.5 6.5 0 0 1 0 13Zm.75-10.25v3.69l2.6 1.56-.75 1.25-3.35-2V6.25h1.5Z"
              />
            </svg>
            Ejecuciones
          </a>
          <button
            type="button"
            class="reset-base inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-slate-700 transition hover:border-slate-300 hover:bg-slate-50 disabled:cursor-not-allowed disabled:opacity-50"
            :disabled="testing || !name"
            @click="testWorkflow"
          >
            <svg
              class="h-4 w-4 text-slate-400"
              viewBox="0 0 20 20"
              fill="currentColor"
            >
              <path d="M6.5 4.5v11l8.5-5.5-8.5-5.5Z" />
            </svg>
            {{ testing ? 'Probando…' : 'Probar' }}
          </button>
          <button
            type="button"
            class="reset-base inline-flex items-center gap-1.5 rounded-xl bg-amber-500 px-4 py-2 text-xs font-semibold text-white shadow-sm transition hover:bg-amber-600 disabled:cursor-not-allowed disabled:opacity-50"
            :disabled="saving"
            @click="saveWorkflow()"
          >
            <svg class="h-4 w-4" viewBox="0 0 20 20" fill="currentColor">
              <path
                d="M4.25 3.5h9.19l2.06 2.06v10.19c0 .41-.34.75-.75.75h-10.5a.75.75 0 0 1-.75-.75V4.25c0-.41.34-.75.75-.75Zm1.25 1.5v3.5h7V5H5.5Zm1 7v3h6.5v-3H6.5Z"
              />
            </svg>
            {{ saving ? 'Guardando…' : 'Guardar cambios' }}
          </button>
        </div>
      </div>
    </header>

    <div class="mx-auto max-w-[1600px] space-y-4 px-6 py-6">
      <div
        v-if="message"
        class="flex items-center gap-2 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm font-medium text-emerald-800"
      >
        <span class="h-2 w-2 rounded-full bg-emerald-500" />
        {{ message }}
        <span
          v-if="lastRun"
          class="ml-auto rounded-full bg-white/70 px-2 py-0.5 text-xs"
        >
          {{ lastRun.status }}
        </span>
      </div>
      <div
        v-if="errorMessage"
        class="flex items-start gap-2 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm font-medium text-red-800"
      >
        <span class="mt-0.5 h-2 w-2 shrink-0 rounded-full bg-red-500" />
        {{ errorMessage }}
      </div>

      <section
        class="grid gap-4 rounded-2xl border border-slate-200/80 bg-white p-4 shadow-sm md:grid-cols-12"
      >
        <label class="block md:col-span-3">
          <span
            class="text-[11px] font-semibold uppercase tracking-wide text-slate-500"
          >
            Nombre
          </span>
          <input v-model="name" :class="inputClass" class="mt-1.5" />
        </label>
        <label class="block md:col-span-5">
          <span
            class="text-[11px] font-semibold uppercase tracking-wide text-slate-500"
          >
            Descripción
          </span>
          <input v-model="description" :class="inputClass" class="mt-1.5" />
        </label>
        <div class="flex flex-wrap items-end gap-4 md:col-span-4">
          <label
            class="flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2.5 text-xs font-semibold text-slate-700"
          >
            <button
              type="button"
              role="switch"
              :aria-checked="enabled"
              class="relative inline-flex h-5 w-9 items-center rounded-full transition"
              :class="enabled ? 'bg-emerald-500' : 'bg-slate-300'"
              @click="enabled = !enabled"
            >
              <span
                class="inline-block h-4 w-4 rounded-full bg-white shadow transition"
                :class="enabled ? 'translate-x-4' : 'translate-x-0.5'"
              />
            </button>
            {{ enabled ? 'Activo' : 'Pausado' }}
          </label>
          <label class="block min-w-36 flex-1">
            <span
              class="text-[11px] font-semibold uppercase tracking-wide text-slate-500"
            >
              Conversación de prueba
            </span>
            <input
              v-model="testConversationId"
              placeholder="ID opcional"
              :class="inputClass"
              class="mt-1.5"
            />
          </label>
        </div>
      </section>

      <div class="grid gap-4 xl:grid-cols-[260px_minmax(0,1fr)_340px]">
        <aside
          class="flex max-h-[72vh] flex-col rounded-2xl border border-slate-200/80 bg-white p-4 shadow-sm"
        >
          <div class="mb-3">
            <h2 class="text-sm font-semibold text-slate-900">
              Nodos disponibles
            </h2>
            <p class="mt-0.5 text-xs text-slate-500">
              Agregá un nodo y conectalo desde la salida a la entrada del
              siguiente.
            </p>
          </div>
          <input
            v-model="nodeSearch"
            :class="inputClass"
            placeholder="Buscar nodo…"
          />
          <div class="mt-3 flex-1 space-y-4 overflow-y-auto pr-1">
            <div>
              <div class="mb-2 flex items-center justify-between">
                <h3
                  class="text-[11px] font-semibold uppercase tracking-wide text-amber-600"
                >
                  Disparadores
                </h3>
                <span
                  class="rounded-full bg-amber-50 px-2 py-0.5 text-[10px] font-semibold text-amber-700"
                >
                  {{ filteredGroupedTypes.triggers.length }}
                </span>
              </div>
              <div class="space-y-1.5">
                <button
                  v-for="item in filteredGroupedTypes.triggers"
                  :key="item.type"
                  type="button"
                  class="reset-base group flex w-full items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-left text-xs font-medium text-slate-700 transition hover:border-amber-300 hover:bg-amber-50/50"
                  @click="addNode(item.type)"
                >
                  <span class="h-2 w-2 shrink-0 rounded-full bg-amber-400" />
                  <span class="min-w-0 flex-1 truncate">{{ item.label }}</span>
                  <span class="text-slate-300 group-hover:text-amber-500">
                    +
                  </span>
                </button>
                <p
                  v-if="!filteredGroupedTypes.triggers.length"
                  class="rounded-lg bg-slate-50 px-2 py-2 text-[11px] text-slate-400"
                >
                  Sin resultados
                </p>
              </div>
            </div>
            <div>
              <div class="mb-2 flex items-center justify-between">
                <h3
                  class="text-[11px] font-semibold uppercase tracking-wide text-sky-600"
                >
                  Acciones
                </h3>
                <span
                  class="rounded-full bg-sky-50 px-2 py-0.5 text-[10px] font-semibold text-sky-700"
                >
                  {{ filteredGroupedTypes.actions.length }}
                </span>
              </div>
              <div class="space-y-1.5">
                <button
                  v-for="item in filteredGroupedTypes.actions"
                  :key="item.type"
                  type="button"
                  class="reset-base group flex w-full items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-left text-xs font-medium text-slate-700 transition hover:border-sky-300 hover:bg-sky-50/50"
                  @click="addNode(item.type)"
                >
                  <span class="h-2 w-2 shrink-0 rounded-full bg-sky-400" />
                  <span class="min-w-0 flex-1 truncate">{{ item.label }}</span>
                  <span class="text-slate-300 group-hover:text-sky-500">+</span>
                </button>
                <p
                  v-if="!filteredGroupedTypes.actions.length"
                  class="rounded-lg bg-slate-50 px-2 py-2 text-[11px] text-slate-400"
                >
                  Sin resultados
                </p>
              </div>
            </div>
          </div>
        </aside>

        <div
          class="relative h-[72vh] min-h-[560px] overflow-auto rounded-2xl border border-slate-200/80 bg-slate-50 shadow-inner"
          @click="pendingConnection = null"
        >
          <div
            class="pointer-events-none sticky left-4 top-4 z-10 inline-flex items-center gap-2 rounded-full border border-slate-200 bg-white/90 px-3 py-1.5 text-[11px] font-medium text-slate-500 shadow-sm backdrop-blur"
            style="width: fit-content"
          >
            <span>{{ nodes.length }} nodos</span>
            <span class="text-slate-300">·</span>
            <span>{{ edges.length }} conexiones</span>
            <span class="text-slate-300">·</span>
            <span>Arrastrá para mover</span>
          </div>
          <div
            class="relative"
            :style="{
              width: `${canvasSize.width}px`,
              height: `${canvasSize.height}px`,
              backgroundImage:
                'radial-gradient(circle, #cbd5e1 1px, transparent 1px)',
              backgroundSize: '22px 22px',
            }"
          >
            <svg
              class="pointer-events-none absolute inset-0 h-full w-full"
              :width="canvasSize.width"
              :height="canvasSize.height"
            >
              <path
                v-for="edge in parsedEdges"
                :key="edge.id"
                :d="edge.path"
                fill="none"
                :stroke="selectedEdgeId === edge.id ? '#f59e0b' : '#94a3b8'"
                stroke-width="2.5"
                stroke-linecap="round"
                class="pointer-events-auto cursor-pointer transition-colors"
                @click.stop="selectedEdgeId = edge.id"
              />
              <path
                v-if="pendingPath"
                :d="pendingPath"
                fill="none"
                stroke="#f59e0b"
                stroke-width="2.5"
                stroke-dasharray="6 5"
                stroke-linecap="round"
              />
            </svg>

            <div
              v-for="node in nodes"
              :key="node.id"
              class="absolute rounded-2xl border-2 bg-white shadow-sm transition-shadow hover:shadow-md"
              :class="
                selectedNodeId === node.id
                  ? 'border-amber-400 shadow-md ring-4 ring-amber-400/15'
                  : 'border-slate-200'
              "
              :style="{
                width: `${NODE_WIDTH}px`,
                left: `${node.position.x}px`,
                top: `${node.position.y}px`,
              }"
              @pointerdown="startDrag(node, $event)"
            >
              <div
                class="flex cursor-grab items-center gap-2.5 border-b border-slate-100 px-3 py-2.5 active:cursor-grabbing"
              >
                <span
                  class="flex h-8 w-8 shrink-0 items-center justify-center rounded-xl text-[11px] font-bold"
                  :class="
                    typeMap[node.type]?.category === 'trigger'
                      ? 'bg-amber-50 text-amber-600'
                      : 'bg-sky-50 text-sky-600'
                  "
                >
                  {{ typeMap[node.type]?.category === 'trigger' ? '⚡' : '▸' }}
                </span>
                <div class="min-w-0 flex-1">
                  <p class="truncate text-xs font-semibold text-slate-900">
                    {{ node.name }}
                  </p>
                  <p class="truncate text-[10px] text-slate-500">
                    {{ typeMap[node.type]?.label || node.type }}
                  </p>
                </div>
                <span
                  class="rounded-full px-1.5 py-0.5 text-[9px] font-semibold uppercase tracking-wide"
                  :class="
                    typeMap[node.type]?.category === 'trigger'
                      ? 'bg-amber-50 text-amber-700'
                      : 'bg-sky-50 text-sky-700'
                  "
                >
                  {{
                    typeMap[node.type]?.category === 'trigger'
                      ? 'trigger'
                      : 'acción'
                  }}
                </span>
              </div>
              <div
                class="flex items-center justify-between px-3 py-2 text-[10px] text-slate-500"
              >
                <span class="truncate">
                  {{ Object.keys(node.config || {}).length }} opción(es)
                </span>
                <span class="truncate font-mono text-[9px] text-slate-400">
                  {{ node.id }}
                </span>
              </div>

              <button
                v-if="typeMap[node.type]?.category !== 'trigger'"
                type="button"
                data-handle="input"
                title="Entrada"
                class="reset-base absolute -left-2.5 top-7 h-4 w-4 rounded-full border-2 border-white shadow-md transition"
                :class="
                  pendingConnection
                    ? 'bg-amber-400 ring-2 ring-amber-200'
                    : 'bg-slate-400 hover:bg-amber-400'
                "
                @click="finishConnection(node.id, $event)"
              />
              <template v-for="handle in outputHandles(node)" :key="handle">
                <div
                  class="absolute right-0 flex items-center"
                  :style="{
                    top:
                      handle === 'true'
                        ? '22px'
                        : handle === 'false'
                          ? '42px'
                          : '25px',
                  }"
                >
                  <span
                    v-if="handleLabel(handle)"
                    class="mr-1.5 text-[9px] font-semibold uppercase text-slate-500"
                  >
                    {{ handleLabel(handle) }}
                  </span>
                  <button
                    type="button"
                    data-handle="output"
                    :title="`Salida ${handle}`"
                    class="reset-base absolute -right-2.5 h-4 w-4 rounded-full border-2 border-white shadow-md transition"
                    :class="
                      pendingConnection?.nodeId === node.id &&
                      pendingConnection?.handle === handle
                        ? 'bg-amber-500 ring-2 ring-amber-200'
                        : 'bg-slate-400 hover:bg-amber-400'
                    "
                    @click="startConnection(node.id, handle, $event)"
                  />
                </div>
              </template>
            </div>
          </div>
        </div>

        <aside
          class="flex max-h-[72vh] flex-col overflow-y-auto rounded-2xl border border-slate-200/80 bg-white p-4 shadow-sm"
        >
          <template v-if="selectedEdgeId">
            <div class="mb-3 flex items-center gap-2">
              <span
                class="flex h-9 w-9 items-center justify-center rounded-xl bg-slate-100 text-slate-500"
              >
                <svg class="h-4 w-4" viewBox="0 0 20 20" fill="currentColor">
                  <path
                    d="M5.5 10a1.5 1.5 0 1 1 3 0 1.5 1.5 0 0 1-3 0Zm6-0a1.5 1.5 0 1 1 3 0 1.5 1.5 0 0 1-3 0Zm-4.56.75h3.12v-1.5H6.94v1.5Z"
                  />
                </svg>
              </span>
              <div>
                <h2 class="text-sm font-semibold text-slate-900">Conexión</h2>
                <p class="text-xs text-slate-500">
                  Une la salida de un nodo con la entrada del siguiente.
                </p>
              </div>
            </div>
            <button
              type="button"
              class="reset-base inline-flex items-center justify-center gap-1.5 rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-xs font-semibold text-red-700 transition hover:bg-red-100"
              @click="removeEdge(selectedEdgeId)"
            >
              Eliminar conexión
            </button>
          </template>
          <template v-else-if="selectedNode">
            <div class="mb-4 flex items-start justify-between gap-3">
              <div class="flex min-w-0 items-start gap-2.5">
                <span
                  class="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl text-sm font-bold"
                  :class="
                    selectedNodeMeta?.category === 'trigger'
                      ? 'bg-amber-50 text-amber-600'
                      : 'bg-sky-50 text-sky-600'
                  "
                >
                  {{ selectedNodeMeta?.category === 'trigger' ? '⚡' : '▸' }}
                </span>
                <div class="min-w-0">
                  <h2 class="truncate text-sm font-semibold text-slate-900">
                    {{ selectedNode.name }}
                  </h2>
                  <p class="mt-0.5 text-xs text-slate-500">
                    {{ selectedNodeMeta?.description }}
                  </p>
                </div>
              </div>
              <button
                type="button"
                class="reset-base shrink-0 rounded-lg px-2 py-1 text-[11px] font-semibold text-red-600 transition hover:bg-red-50"
                @click="removeNode(selectedNode.id)"
              >
                Eliminar
              </button>
            </div>
            <label class="mb-4 block">
              <span
                class="text-[11px] font-semibold uppercase tracking-wide text-slate-500"
              >
                Nombre del nodo
              </span>
              <input
                v-model="selectedNode.name"
                :class="inputClass"
                class="mt-1.5"
              />
            </label>
            <div v-if="selectedNodeMeta?.fields?.length" class="space-y-4">
              <label
                v-for="field in selectedNodeMeta.fields"
                :key="field.key"
                class="block"
              >
                <template v-if="field.type === 'boolean'">
                  <span
                    class="flex cursor-pointer items-center justify-between gap-3 rounded-xl border border-slate-200 bg-slate-50/70 px-3 py-2.5"
                  >
                    <span class="text-xs font-medium text-slate-700">{{
                      field.label
                    }}</span>
                    <input
                      v-model="selectedNode.config[field.key]"
                      type="checkbox"
                      class="h-4 w-4 rounded border-slate-300 accent-amber-500"
                    />
                  </span>
                </template>
                <template v-else>
                  <span
                    class="text-[11px] font-semibold uppercase tracking-wide text-slate-500"
                  >
                    {{ field.label }}
                  </span>
                  <select
                    v-if="field.type === 'select'"
                    v-model="selectedNode.config[field.key]"
                    :class="inputClass"
                    class="mt-1.5"
                  >
                    <option
                      v-for="option in field.options"
                      :key="option.value"
                      :value="option.value"
                    >
                      {{ option.label }}
                    </option>
                  </select>
                  <input
                    v-else-if="field.type === 'number'"
                    v-model.number="selectedNode.config[field.key]"
                    type="number"
                    :class="inputClass"
                    class="mt-1.5"
                  />
                  <textarea
                    v-else-if="
                      field.type === 'textarea' || field.type === 'json'
                    "
                    v-model="selectedNode.config[field.key]"
                    :rows="field.type === 'json' ? 4 : 5"
                    :placeholder="field.placeholder"
                    class="mt-1.5 font-mono text-[11px] leading-relaxed"
                    :class="[inputClass]"
                  />
                  <input
                    v-else
                    v-model="selectedNode.config[field.key]"
                    :placeholder="field.placeholder"
                    :class="inputClass"
                    class="mt-1.5"
                  />
                </template>
              </label>
            </div>
            <div
              v-else
              class="rounded-xl border border-dashed border-slate-200 bg-slate-50/70 px-3 py-4 text-center text-xs text-slate-500"
            >
              Este nodo no tiene configuración.
            </div>
          </template>
          <div
            v-else
            class="flex flex-1 flex-col items-center justify-center rounded-xl border border-dashed border-slate-200 bg-slate-50/50 px-4 py-10 text-center"
          >
            <span
              class="mb-2 flex h-10 w-10 items-center justify-center rounded-2xl bg-white text-slate-400 shadow-sm"
            >
              <svg class="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
                <path
                  d="M10 3.5a1.25 1.25 0 0 1 1.25 1.25v4h4a1.25 1.25 0 0 1 0 2.5h-4v4a1.25 1.25 0 0 1-2.5 0v-4h-4a1.25 1.25 0 0 1 0-2.5h4v-4A1.25 1.25 0 0 1 10 3.5Z"
                />
              </svg>
            </span>
            <p class="text-xs font-medium text-slate-600">Seleccioná un nodo</p>
            <p class="mt-1 text-[11px] leading-relaxed text-slate-400">
              Tocalo en el canvas para editar sus opciones o agregá uno nuevo
              desde la paleta.
            </p>
          </div>
        </aside>
      </div>
    </div>
  </div>
</template>
