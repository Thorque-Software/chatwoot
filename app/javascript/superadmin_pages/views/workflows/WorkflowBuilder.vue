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

const NODE_WIDTH = 250;
const NODE_HEADER_HEIGHT = 46;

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

const nodeHeight = node => {
  const config = node.config || {};
  if (Object.keys(config).length === 0) return NODE_HEADER_HEIGHT + 18;
  return NODE_HEADER_HEIGHT + 26;
};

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
  'w-full rounded border border-n-weak bg-n-background px-2 py-1 text-sm text-n-slate-12';
</script>

<!-- eslint-disable vue/no-bare-strings-in-template, @intlify/vue-i18n/no-raw-text, vue/no-static-inline-styles -->
<template>
  <div class="space-y-4 p-6">
    <header class="flex flex-wrap items-center justify-between gap-3">
      <div>
        <h1 class="text-xl font-semibold text-n-slate-12">
          Constructor de workflows
        </h1>
        <p class="text-xs text-n-slate-11">
          Arrastrá los nodos, conectá las salidas con las entradas y guardá.
        </p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <a v-if="runsUrl" :href="runsUrl" class="button">Ejecuciones</a>
        <a :href="indexUrl" class="button">Volver</a>
        <button
          type="button"
          class="button"
          :disabled="saving"
          @click="saveWorkflow()"
        >
          {{ saving ? 'Guardando…' : 'Guardar' }}
        </button>
        <button
          type="button"
          class="button"
          :disabled="testing || !name"
          @click="testWorkflow"
        >
          {{ testing ? 'Probando…' : 'Probar' }}
        </button>
      </div>
    </header>

    <div
      v-if="message"
      class="rounded border border-green-300 bg-green-50 px-3 py-2 text-sm text-green-800"
    >
      {{ message }}
      <span v-if="lastRun">{{ lastRun.status }}</span>
    </div>
    <div
      v-if="errorMessage"
      class="rounded border border-red-300 bg-red-50 px-3 py-2 text-sm text-red-800"
    >
      {{ errorMessage }}
    </div>

    <div
      class="grid gap-3 rounded border border-n-weak bg-n-slate-1 p-3 md:grid-cols-4"
    >
      <label class="text-sm text-n-slate-12">
        Nombre
        <input v-model="name" :class="inputClass" class="mt-1" />
      </label>
      <label class="text-sm text-n-slate-12 md:col-span-2">
        Descripción
        <input v-model="description" :class="inputClass" class="mt-1" />
      </label>
      <div class="flex items-end gap-3">
        <label class="flex items-center gap-2 text-sm text-n-slate-12">
          <input v-model="enabled" type="checkbox" /> Activo
        </label>
        <label class="text-sm text-n-slate-12">
          ID conversación para probar
          <input
            v-model="testConversationId"
            placeholder="Opcional"
            :class="inputClass"
            class="mt-1 w-28"
          />
        </label>
      </div>
    </div>

    <div class="grid gap-4 lg:grid-cols-[210px_1fr_300px]">
      <aside class="rounded border border-n-weak bg-n-slate-1 p-3">
        <h2 class="mb-2 text-sm font-medium text-n-slate-12">Disparadores</h2>
        <div class="mb-4 space-y-1">
          <button
            v-for="item in groupedTypes.triggers"
            :key="item.type"
            type="button"
            class="block w-full rounded border border-n-weak px-2 py-1.5 text-left text-xs text-n-slate-12 hover:bg-slate-25"
            @click="addNode(item.type)"
          >
            {{ item.label }}
          </button>
        </div>
        <h2 class="mb-2 text-sm font-medium text-n-slate-12">Acciones</h2>
        <div class="space-y-1">
          <button
            v-for="item in groupedTypes.actions"
            :key="item.type"
            type="button"
            class="block w-full rounded border border-n-weak px-2 py-1.5 text-left text-xs text-n-slate-12 hover:bg-slate-25"
            @click="addNode(item.type)"
          >
            {{ item.label }}
          </button>
        </div>
      </aside>

      <div
        class="relative h-[640px] overflow-auto rounded border border-n-weak bg-slate-50"
        @click="pendingConnection = null"
      >
        <div
          class="relative"
          :style="{
            width: `${canvasSize.width}px`,
            height: `${canvasSize.height}px`,
            backgroundImage:
              'radial-gradient(circle, #cbd5e1 1px, transparent 1px)',
            backgroundSize: '20px 20px',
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
              :stroke="selectedEdgeId === edge.id ? '#1f93ff' : '#64748b'"
              stroke-width="2"
              class="pointer-events-auto cursor-pointer"
              @click.stop="selectedEdgeId = edge.id"
            />
            <path
              v-if="pendingPath"
              :d="pendingPath"
              fill="none"
              stroke="#1f93ff"
              stroke-width="2"
              stroke-dasharray="6 4"
            />
          </svg>

          <div
            v-for="node in nodes"
            :key="node.id"
            class="absolute rounded-lg border bg-white shadow-sm"
            :class="
              selectedNodeId === node.id
                ? 'border-woot-500 ring-2 ring-woot-500/20'
                : 'border-slate-300'
            "
            :style="{
              width: `${NODE_WIDTH}px`,
              left: `${node.position.x}px`,
              top: `${node.position.y}px`,
            }"
            @pointerdown="startDrag(node, $event)"
          >
            <div
              class="flex cursor-grab items-center justify-between gap-2 border-b border-slate-200 px-3 py-2"
            >
              <div class="min-w-0">
                <p class="truncate text-xs font-semibold text-slate-800">
                  {{ node.name }}
                </p>
                <p class="truncate text-[10px] text-slate-500">
                  {{ typeMap[node.type]?.label || node.type }}
                </p>
              </div>
              <span
                v-if="typeMap[node.type]?.category === 'trigger'"
                class="rounded bg-amber-100 px-1.5 py-0.5 text-[10px] font-medium text-amber-800"
              >
                Trigger
              </span>
            </div>
            <div
              class="flex items-center justify-between px-3 py-2 text-[10px] text-slate-500"
              :style="{ height: `${nodeHeight(node) - NODE_HEADER_HEIGHT}px` }"
            >
              <span class="truncate">
                {{ Object.keys(node.config || {}).length }} opción(es)
              </span>
            </div>

            <button
              v-if="typeMap[node.type]?.category !== 'trigger'"
              type="button"
              data-handle="input"
              title="Entrada"
              class="absolute -left-2 top-7 h-4 w-4 rounded-full border-2 border-white bg-slate-500 shadow"
              :class="pendingConnection ? 'bg-woot-500' : ''"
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
                  class="mr-1 text-[10px] font-medium text-slate-600"
                >
                  {{ handleLabel(handle) }}
                </span>
                <button
                  type="button"
                  data-handle="output"
                  :title="`Salida ${handle}`"
                  class="absolute -right-2 h-4 w-4 rounded-full border-2 border-white shadow"
                  :class="
                    pendingConnection?.nodeId === node.id &&
                    pendingConnection?.handle === handle
                      ? 'bg-woot-500'
                      : 'bg-slate-500'
                  "
                  @click="startConnection(node.id, handle, $event)"
                />
              </div>
            </template>
          </div>
        </div>
      </div>

      <aside class="rounded border border-n-weak bg-n-slate-1 p-3">
        <template v-if="selectedEdgeId">
          <h2 class="mb-2 text-sm font-medium text-n-slate-12">Conexión</h2>
          <p class="mb-3 text-xs text-n-slate-11">
            Seleccionaste una conexión entre nodos.
          </p>
          <button
            type="button"
            class="button"
            @click="removeEdge(selectedEdgeId)"
          >
            Eliminar conexión
          </button>
        </template>
        <template v-else-if="selectedNode">
          <div class="mb-3 flex items-start justify-between gap-2">
            <div>
              <h2 class="text-sm font-medium text-n-slate-12">
                {{ selectedNode.name }}
              </h2>
              <p class="text-xs text-n-slate-11">
                {{ selectedNodeMeta?.description }}
              </p>
            </div>
            <button
              type="button"
              class="text-xs text-red-600"
              @click="removeNode(selectedNode.id)"
            >
              Eliminar
            </button>
          </div>
          <label class="mb-3 block text-xs text-n-slate-12">
            Nombre del nodo
            <input
              v-model="selectedNode.name"
              :class="inputClass"
              class="mt-1"
            />
          </label>
          <div v-if="selectedNodeMeta?.fields?.length" class="space-y-3">
            <label
              v-for="field in selectedNodeMeta.fields"
              :key="field.key"
              class="block text-xs text-n-slate-12"
            >
              {{ field.label }}
              <select
                v-if="field.type === 'select'"
                v-model="selectedNode.config[field.key]"
                :class="inputClass"
                class="mt-1"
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
                v-else-if="field.type === 'boolean'"
                v-model="selectedNode.config[field.key]"
                type="checkbox"
                class="ml-2"
              />
              <input
                v-else-if="field.type === 'number'"
                v-model.number="selectedNode.config[field.key]"
                type="number"
                :class="inputClass"
                class="mt-1"
              />
              <textarea
                v-else-if="field.type === 'textarea' || field.type === 'json'"
                v-model="selectedNode.config[field.key]"
                :rows="field.type === 'json' ? 4 : 5"
                :placeholder="field.placeholder"
                class="mt-1 font-mono"
                :class="[inputClass]"
              />
              <input
                v-else
                v-model="selectedNode.config[field.key]"
                :placeholder="field.placeholder"
                :class="inputClass"
                class="mt-1"
              />
            </label>
          </div>
          <p v-else class="text-xs text-n-slate-11">
            Este nodo no tiene configuración.
          </p>
        </template>
        <p v-else class="text-xs text-n-slate-11">
          Seleccioná un nodo o agregá uno desde la paleta.
        </p>
      </aside>
    </div>
  </div>
</template>
