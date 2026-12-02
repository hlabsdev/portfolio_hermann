defmodule PortfolioHermannWeb.ProjectsLive do
  use PortfolioHermannWeb, :live_view
  alias PortfolioHermann.Projects
  import PortfolioHermannWeb.Helpers
  alias Phoenix.LiveView.JS
  @impl true
  def mount(_params, _session, socket) do
    projects = Projects.list_projects()
    all_tags = get_all_tags(projects)

    all_years =
      projects
      |> Enum.map(& &1["year"])
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()
      |> Enum.sort(:desc)

    all_techs = get_all_techs(projects)

    socket =
      socket
      |> assign(:projects, projects)
      |> assign(:filtered_projects, projects)
      |> assign(:all_tags, all_tags)
      |> assign(:all_years, all_years)
      |> assign(:all_techs, all_techs)
      |> assign(:selected_tags, [])
      |> assign(:selected_techs, [])
      |> assign(:selected_year, "all")
      |> assign(:view_mode, :grid)
      |> assign(:sort_by, :recent)
      |> assign(:search_query, "")
      |> assign(:show_details, false)
      |> assign(:selected_project, nil)

    {:ok, socket}
  end

  @impl true
  def handle_event("toggle_view", %{"mode" => mode}, socket) do
    {:noreply, assign(socket, :view_mode, view_mode(mode))}
  end

  @impl true
  def handle_event("toggle_tag", %{"tag" => tag}, socket) do
    selected_tags = toggle_tag(socket.assigns.selected_tags, tag)

    filtered_projects =
      filter_projects(
        socket.assigns.projects,
        selected_tags,
        socket.assigns.selected_year,
        socket.assigns.search_query,
        socket.assigns.selected_techs
      )

    {:noreply, assign(socket, selected_tags: selected_tags, filtered_projects: filtered_projects)}
  end

  @impl true
  def handle_event("filter_year", %{"year" => year}, socket) do
    filtered_projects =
      filter_projects(
        socket.assigns.projects,
        socket.assigns.selected_tags,
        year,
        socket.assigns.search_query,
        socket.assigns.selected_techs
      )

    {:noreply, assign(socket, selected_year: year, filtered_projects: filtered_projects)}
  end

  @impl true
  def handle_event("search", %{"query" => query}, socket) do
    filtered_projects =
      filter_projects(
        socket.assigns.projects,
        socket.assigns.selected_tags,
        socket.assigns.selected_year,
        query,
        socket.assigns.selected_techs
      )

    {:noreply, assign(socket, search_query: query, filtered_projects: filtered_projects)}
  end

  @impl true
  def handle_event("sort", %{"by" => sort_by}, socket) do
    sort_by = sort_key(sort_by)
    sorted_projects = sort_projects(socket.assigns.filtered_projects, sort_by)

    {:noreply, assign(socket, sort_by: sort_by, filtered_projects: sorted_projects)}
  end

  @impl true
  def handle_event("like_project", %{"id" => id}, socket) do
    Projects.increment_like(id)
    projects = Projects.list_projects()

    filtered_projects =
      filter_projects(
        projects,
        socket.assigns.selected_tags,
        socket.assigns.selected_year,
        socket.assigns.search_query,
        socket.assigns.selected_techs
      )

    {:noreply, assign(socket, projects: projects, filtered_projects: filtered_projects)}
  end

  @impl true
  def handle_event("toggle_tech", %{"tech" => tech}, socket) do
    selected_techs = toggle_tech(socket.assigns.selected_techs, tech)

    filtered_projects =
      filter_projects(
        socket.assigns.projects,
        socket.assigns.selected_tags,
        socket.assigns.selected_year,
        socket.assigns.search_query,
        selected_techs
      )

    {:noreply,
     assign(socket, selected_techs: selected_techs, filtered_projects: filtered_projects)}
  end

  @impl true
  def handle_event("show_project_details", %{"id" => id}, socket) do
    project = Enum.find(socket.assigns.projects, &(&1["id"] == id))
    {:noreply, socket |> assign(:selected_project, project) |> assign(:show_details, true)}
  end

  @impl true
  def handle_event("close_details", _, socket) do
    {:noreply, socket |> assign(:show_details, false) |> assign(:selected_project, nil)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      <!-- Filtres et contrôles -->
      <div class="mb-8 space-y-4">
        <div class="flex flex-wrap items-center justify-between gap-4">
          <h1 class="text-3xl font-bold text-gray-900 dark:text-white">Mes Projets</h1>

          <div class="flex items-center space-x-4">
            <button
              type="button"
              phx-click={JS.push("toggle_view", value: %{mode: "grid"})}
              class={"p-2 rounded-lg #{if @view_mode == :grid, do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300", else: "text-gray-500 hover:text-indigo-600 dark:hover:text-indigo-400"}"}
            >
              <.icon name="hero-squares-2x2" class="w-6 h-6" />
            </button>

            <button
              type="button"
              phx-click={JS.push("toggle_view", value: %{mode: "list"})}
              class={"p-2 rounded-lg #{if @view_mode == :list, do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300", else: "text-gray-500 hover:text-indigo-600 dark:hover:text-indigo-400"}"}
            >
              <.icon name="hero-bars-3" class="w-6 h-6" />
            </button>
          </div>
        </div>
        <!-- Filtres -->
        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
          <!-- Recherche -->
          <div>
            <form phx-change="search" class="relative">
              <input
                type="text"
                name="query"
                value={@search_query}
                placeholder="Rechercher..."
                class="w-full px-4 py-2 rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
              />
              <div class="absolute right-3 top-2.5 text-gray-400">
                <.icon name="hero-magnifying-glass" class="w-5 h-5" />
              </div>
            </form>
          </div>
          <!-- Année -->
          <div>
            <form phx-change="filter_year">
              <select
                phx-change="filter_year"
                name="year"
                class="w-full px-4 py-2 rounded-lg border border-gray-300 dark:border-gray-700 bg-white dark:bg-gray-800 text-gray-900 dark:text-white focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
              >
                <option value="all">Toutes les années</option>

                <%= for year <- @all_years do %>
                  <option value={year} selected={@selected_year == to_string(year)}>
                    {year}
                  </option>
                <% end %>
              </select>
            </form>
          </div>
          <!-- Tri -->
          <div class="flex gap-2">
            <button
              type="button"
              phx-click={JS.push("sort", value: %{by: "recent"})}
              class={"px-3 py-1 rounded-full text-sm font-medium
                #{if @sort_by == :recent,
                  do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300",
                  else: "bg-gray-100 text-gray-700 dark:bg-gray-800 dark:text-gray-300"}"}
            >
              Plus récent
            </button>

            <button
              type="button"
              phx-click={JS.push("sort", value: %{by: "popular"})}
              class={"px-3 py-1 rounded-full text-sm font-medium
                #{if @sort_by == :popular,
                  do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300",
                  else: "bg-gray-100 text-gray-700 dark:bg-gray-800 dark:text-gray-300"}"}
            >
              Populaire
            </button>

            <button
              type="button"
              phx-click={JS.push("sort", value: %{by: "likes"})}
              class={"px-3 py-1 rounded-full text-sm font-medium
                #{if @sort_by == :likes,
                  do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300",
                  else: "bg-gray-100 text-gray-700 dark:bg-gray-800 dark:text-gray-300"}"}
            >
              Likes
            </button>
          </div>
        </div>
        <!-- Techs -->
        <p class="text-xl font-bold text-gray-900 dark:text-white mb-8">Technologies</p>

        <div class="flex flex-wrap gap-2">
          <%= for tech <- @all_techs do %>
            <button
              type="button"
              phx-click={JS.push("toggle_tech", value: %{tech: tech})}
              class={"px-3 py-1 rounded-full text-sm font-medium
                  #{if tech in @selected_techs,
                    do: "bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300",
                    else: "bg-gray-100 text-gray-700 dark:bg-gray-800 dark:text-gray-300 hover:bg-indigo-50 dark:hover:bg-indigo-900/50"}"}
            >
              {tech}
            </button>
          <% end %>
        </div>
        <!-- Tags -->
        <p class="text-xl font-bold text-gray-900 dark:text-white mb-8">Tags</p>

        <div class="flex flex-wrap gap-2">
          <%= for tag <- @all_tags do %>
            <button
              type="button"
              phx-click={JS.push("toggle_tag", value: %{tag: tag})}
              class={"px-3 py-1 rounded-full text-sm font-medium
                #{if tag in @selected_tags,
                  do: "bg-[#f39d8d] text-white dark:bg-[#8B4513] dark:text-white",
                  else: "bg-gray-100 text-gray-700 dark:bg-gray-800 dark:text-gray-300 hover:bg-[#f39d8d]/10 dark:hover:bg-[#8B4513]/20"}"}
            >
              {tag}
            </button>
          <% end %>
        </div>
      </div>
      <!-- Liste des projets -->
      <%= if @view_mode == :grid do %>
        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          <%= for project <- @filtered_projects do %>
            <div class="bg-white dark:bg-gray-800 rounded-xl shadow-lg overflow-hidden hover:scale-105 hover:shadow-xl transition-shadow duration-300">
              <div class="relative aspect-[4/3] bg-gray-200 dark:bg-gray-700">
                <%= if project["logo_url"] && project["logo_url"] != "" do %>
                  <img
                    src={project["logo_url"]}
                    alt={project["title"]}
                    class="w-full h-full object-cover"
                  />
                <% else %>
                  <div class="w-full h-full flex items-center justify-center bg-gray-100 dark:bg-gray-700">
                    <.icon name="hero-photo" class="w-12 h-12 text-gray-400" />
                  </div>
                <% end %>
              </div>

              <div class="p-6">
                <h3 class="text-xl font-semibold text-gray-900 dark:text-white mb-2">
                  {project["title"]}
                  <%= if project["year"] do %>
                    <b class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-orange-200 text-orange-800">{project[
                      "year"
                    ]}</b>
                  <% end %>
                </h3>

                <p class="text-gray-600 dark:text-gray-400 mb-4 line-clamp-2">
                  {project["desc"]}
                </p>
                Technos:
                <div class="flex flex-wrap gap-2 mb-4">
                  <%= for tech <- project["techs"] || [] do %>
                    <span class="px-2 py-1 text-xs font-medium bg-blue-100 text-blue-700 dark:bg-blue-900 dark:text-blue-300 rounded">
                      {tech}
                    </span>
                  <% end %>
                </div>
                Tags:
                <div class="flex flex-wrap gap-2 mb-4">
                  <%= for tag <- project["tags"] || [] do %>
                    <span class="px-2 py-1 text-xs font-medium bg-[#f39d8d]/10 text-[#8B4513] dark:bg-[#8B4513]/20 dark:text-[#f39d8d] rounded">
                      {tag}
                    </span>
                  <% end %>
                </div>

                <div class="flex justify-between items-center">
                  <div class="flex items-center space-x-2 text-sm text-gray-600 dark:text-gray-400">
                    <div class="flex items-center space-x-1">
                      <.icon name="hero-eye" class="w-4 h-4" /> <span>{stat(project, "views")}</span>
                    </div>

                    <button
                      type="button"
                      phx-click={JS.push("like_project", value: %{id: project["id"]})}
                      class="ml-2 flex items-center space-x-1 hover:text-[#f39d8d] dark:hover:text-[#f39d8d] transition-colors duration-200"
                    >
                      <.icon name="hero-heart" class="w-4 h-4" />
                      <span>{stat(project, "likes")}</span>
                    </button>
                  </div>
                </div>

                <%= if project["demo_urls"] && length(project["demo_urls"]) > 0 do %>
                  <div class="mt-4 flex flex-wrap gap-2">
                    <%= for demo <- project["demo_urls"] do %>
                      <a
                        href={demo["url"]}
                        target="_blank"
                        rel="noopener noreferrer"
                        class="flex items-center px-3 py-1 rounded-full bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300 hover:bg-indigo-200 dark:hover:bg-indigo-800 text-sm transition-colors duration-200"
                      >
                        <.icon name="hero-play" class="w-4 h-4 mr-1" /> {demo["label"]}
                      </a>
                    <% end %>
                  </div>
                <% end %>

                <%= if project["source_urls"] && length(project["source_urls"]) > 0 do %>
                  <div class="mt-4 flex flex-wrap gap-2">
                    <%= for source <- project["source_urls"] do %>
                      <a
                        href={source["url"]}
                        target="_blank"
                        rel="noopener noreferrer"
                        class="flex items-center px-3 py-1 rounded-full bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300 hover:bg-indigo-200 dark:hover:bg-indigo-800 text-sm transition-colors duration-200"
                      >
                        <.icon name="hero-code-bracket-square" class="w-4 h-4 mr-1" /> {source[
                          "label"
                        ]}
                      </a>
                    <% end %>
                  </div>
                <% end %>

                <div class="bottom-6 right-8 flex items-center justify-end mt-4">
                  <button
                    phx-click={JS.push("show_project_details", value: %{id: project["id"]})}
                    class="flex items-center px-3 py-1 rounded-lg bg-orange-100 text-orange-600 hover:text-orange-700 dark:text-orange-400 dark:hover:text-orange-300 transition-colors duration-200"
                  >
                    Details →
                  </button>
                </div>
              </div>
            </div>
          <% end %>
        </div>
      <% else %>
        <div class="bg-white dark:bg-gray-800 overflow-hidden shadow rounded-lg">
          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-gray-200 dark:divide-gray-700">
              <thead class="bg-gray-50 dark:bg-gray-900">
                <tr>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                    Projet
                  </th>

                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                    Technos
                  </th>

                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                    Stats
                  </th>

                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                    Liens
                  </th>

                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                    Détails
                  </th>
                </tr>
              </thead>

              <tbody class="bg-white dark:bg-gray-800 divide-y divide-gray-200 dark:divide-gray-700">
                <%= for project <- @filtered_projects do %>
                  <tr class="hover:bg-gray-50 dark:hover:bg-gray-900 transition-colors duration-200">
                    <td class="px-6 py-4 whitespace-nowrap">
                      <div class="flex items-center">
                        <div class="h-10 w-10 flex-shrink-0">
                          <%= if project["logo_url"] && project["logo_url"] != "" do %>
                            <img
                              src={project["logo_url"]}
                              alt={project["title"]}
                              class="h-10 w-10 rounded object-cover"
                            />
                          <% else %>
                            <div class="h-10 w-10 rounded object-cover flex items-center justify-center bg-gray-100 dark:bg-gray-700">
                              <.icon name="hero-photo" class="w-4 h-4 text-gray-400" />
                            </div>
                          <% end %>
                        </div>

                        <div class="ml-4">
                          <div class="text-sm font-medium text-gray-900 dark:text-white">
                            {project["title"]}
                            <%= if project["year"] do %>
                              <b class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-orange-200 text-orange-800">{project[
                                "year"
                              ]}</b>
                            <% end %>
                          </div>

                          <div class="text-sm text-gray-500 dark:text-gray-400 line-clamp-1">
                            {limit_text(project["desc"], 60)}
                          </div>
                        </div>
                      </div>
                    </td>

                    <td class="px-6 py-4 text-sm text-gray-900 dark:text-white max-w-xs overflow-hidden">
                      <div class="flex flex-wrap gap-2">
                        <%= for tech <- project["techs"] || [] do %>
                          <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-indigo-100 text-indigo-800">
                            {tech}
                          </span>
                        <% end %>
                      </div>
                    </td>

                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500 dark:text-gray-400">
                      <div class="flex items-center space-x-4">
                        <div class="flex items-center space-x-1">
                          <.icon name="hero-eye" class="w-4 h-4" />
                          <span>{stat(project, "views")}</span>
                        </div>

                        <button
                          type="button"
                          phx-click={JS.push("like_project", value: %{id: project["id"]})}
                          class="flex items-center space-x-1 hover:text-[#f39d8d] dark:hover:text-[#f39d8d] transition-colors duration-200"
                        >
                          <.icon name="hero-heart" class="w-4 h-4" />
                          <span>{stat(project, "likes")}</span>
                        </button>
                      </div>
                    </td>

                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500 dark:text-gray-400">
                      <div class="flex space-x-2">
                        <%= if project["source_urls"] && length(project["source_urls"]) > 0 do %>
                          <a
                            href={hd(project["source_urls"])["url"]}
                            target="_blank"
                            rel="noopener noreferrer"
                            class="text-indigo-600 hover:text-indigo-700 dark:text-indigo-400 dark:hover:text-indigo-300 transition-colors duration-200"
                            title="Voir le code source"
                          >
                            <.icon name="hero-code-bracket" class="w-5 h-5" />
                          </a>
                        <% end %>

                        <%= if project["demo_urls"] && length(project["demo_urls"]) > 0 do %>
                          <%= for demo <- project["demo_urls"] do %>
                            <a
                              href={demo["url"]}
                              target="_blank"
                              rel="noopener noreferrer"
                              class="text-indigo-600 hover:text-indigo-700 dark:text-indigo-400 dark:hover:text-indigo-300 transition-colors duration-200"
                              title={demo["label"]}
                            >
                              <.icon name="hero-play" class="w-5 h-5" />
                            </a>
                          <% end %>
                        <% end %>
                      </div>
                    </td>

                    <td class="px-6 py-4 whitespace-nowrap">
                      <div class="text-sm text-gray-900 dark:text-white">
                        <button
                          phx-click={JS.push("show_project_details", value: %{id: project["id"]})}
                          class="text-orange-600 hover:text-orange-700 dark:text-orange-400 dark:hover:text-orange-300 transition-colors duration-200"
                          title="Voir les details"
                        >
                          <.icon name="hero-eye" class="w-5 h-5" />
                        </button>
                      </div>
                    </td>
                  </tr>
                <% end %>
              </tbody>
            </table>
          </div>
        </div>
      <% end %>
      <%!-- Modal detail --%>
      <%= if @show_details do %>
        <.modal id="detail-project-modal" show={@show_details} on_cancel={JS.push("close_details")}>
          <div class="mt-6 grid grid-cols-1 gap-6">
            <div>
              <h4 class="text-lg font-medium text-gray-900 mb-2">
                {@selected_project["title"]}
              </h4>
            </div>

            <div class="aspect-[9/6] bg-gray-200 dark:bg-gray-700 rounded-lg overflow-hidden">
              <%= if @selected_project["logo_url"] && @selected_project["logo_url"] != "" do %>
                <img
                  src={@selected_project["logo_url"]}
                  alt={@selected_project["title"]}
                  class="w-full h-full object-cover"
                />
              <% else %>
                <div class="w-full h-full flex items-center justify-center">
                  <.icon name="hero-photo" class="w-12 h-12 text-gray-400" />
                </div>
              <% end %>
            </div>

            <div class="space-y-4">
              <div>
                <h4 class="text-lg font-medium text-gray-900 mb-2">
                  Description
                </h4>

                <p class="text-gray-600 dark:text-gray-400">
                  {@selected_project["desc"]}
                </p>
              </div>

              <div>
                <h4 class="text-lg font-medium text-gray-900 mb-2">
                  Technologies
                </h4>

                <div class="flex flex-wrap gap-2">
                  <%= for tech <- if is_list(@selected_project["techs"]), do: @selected_project["techs"], else: String.split(@selected_project["techs"] || "", ",") do %>
                    <span class="px-2 py-1 text-sm font-medium bg-blue-100 text-blue-700 dark:bg-blue-900 dark:text-blue-300 rounded">
                      {if is_binary(tech), do: String.trim(tech), else: tech}
                    </span>
                  <% end %>
                </div>
              </div>

              <div>
                <h4 class="text-lg font-medium text-gray-900 dark:text-white mb-2">Tags</h4>

                <div class="flex flex-wrap gap-2">
                  <%= for tag <- @selected_project["tags"] || [] do %>
                    <span class="px-2 py-1 text-sm font-medium bg-[#f39d8d]/10 text-[#8B4513] dark:bg-[#8B4513]/20 dark:text-[#f39d8d] rounded">
                      {tag}
                    </span>
                  <% end %>
                </div>
              </div>

              <div>
                <h4 class="text-lg font-medium text-gray-900 mb-2">
                  Statistiques
                </h4>

                <div class="flex items-center gap-4">
                  <div class="flex items-center gap-1">
                    <.icon name="hero-eye" class="w-5 h-5 text-gray-500 dark:text-gray-400" />
                    <span class="text-gray-600 dark:text-gray-400">
                      {stat(@selected_project, "views")} vues
                    </span>
                  </div>

                  <div class="flex items-center gap-1">
                    <.icon name="hero-heart" class="w-5 h-5 text-gray-500 dark:text-gray-400" />
                    <span class="text-gray-600 dark:text-gray-400">
                      {stat(@selected_project, "likes")} likes
                    </span>
                  </div>
                </div>
              </div>

              <div>
                <h4 class="text-lg font-medium text-gray-900 mb-2">Liens</h4>

                <div class="flex flex-wrap gap-2">
                  <%= if @selected_project["source_urls"] && length(@selected_project["source_urls"]) > 0 do %>
                    <%= for source <- @selected_project["source_urls"] do %>
                      <a
                        href={source["url"]}
                        target="_blank"
                        rel="noopener noreferrer"
                        class="inline-flex items-center px-3 py-1 rounded-lg bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300 hover:bg-indigo-200 dark:hover:bg-indigo-800 transition-colors duration-200"
                      >
                        <.icon name="hero-code-bracket-square" class="w-4 h-4 mr-1" /> {source[
                          "label"
                        ]}
                      </a>
                    <% end %>
                  <% end %>

                  <%= if @selected_project["demo_urls"] && length(@selected_project["demo_urls"]) > 0 do %>
                    <%= for demo <- @selected_project["demo_urls"] do %>
                      <a
                        href={demo["url"]}
                        target="_blank"
                        rel="noopener noreferrer"
                        class="inline-flex items-center px-3 py-1 rounded-lg bg-indigo-100 text-indigo-700 dark:bg-indigo-900 dark:text-indigo-300 hover:bg-indigo-200 dark:hover:bg-indigo-800 transition-colors duration-200"
                      >
                        <.icon name="hero-play" class="w-4 h-4 mr-1" /> {demo["label"]}
                      </a>
                    <% end %>
                  <% end %>
                </div>
              </div>
            </div>
          </div>
        </.modal>
      <% end %>
    </div>
    """
  end

  defp get_all_tags(projects) do
    projects
    |> Enum.flat_map(&list_field(&1, "tags"))
    |> Enum.uniq()
    |> Enum.sort()
  end

  defp get_all_techs(projects) do
    projects
    |> Enum.flat_map(&list_field(&1, "techs"))
    |> Enum.uniq()
    |> Enum.sort()
  end

  # Accès tolérant aux données partielles : un projet sans "stats" ne doit pas
  # faire planter le rendu ni les tris.
  defp stat(project, field) do
    case project do
      %{"stats" => stats} when is_map(stats) -> Map.get(stats, field) || 0
      _ -> 0
    end
  end

  defp list_field(map, field) when is_map(map) do
    case Map.get(map, field) do
      list when is_list(list) -> list
      _ -> []
    end
  end

  defp list_field(_map, _field), do: []

  defp toggle_tag(selected_tags, tag) do
    if tag in selected_tags do
      List.delete(selected_tags, tag)
    else
      [tag | selected_tags]
    end
  end

  defp toggle_tech(selected_techs, tech) do
    if tech in selected_techs do
      List.delete(selected_techs, tech)
    else
      [tech | selected_techs]
    end
  end

  defp filter_projects(projects, tags, year, query, techs) do
    projects
    |> filter_by_tags(tags)
    |> filter_by_year(year)
    |> filter_by_search(query)
    |> filter_by_techs(techs)
  end

  defp filter_by_tags(projects, []), do: projects

  defp filter_by_tags(projects, tags) do
    Enum.filter(projects, fn project ->
      Enum.all?(tags, &(&1 in (project["tags"] || [])))
    end)
  end

  defp filter_by_year(projects, "all"), do: projects

  defp filter_by_year(projects, year) when is_binary(year) do
    Enum.filter(projects, &(to_string(&1["year"]) == year))
  end

  defp filter_by_search(projects, ""), do: projects

  defp filter_by_search(projects, query) do
    query = String.downcase(query)

    Enum.filter(projects, fn project ->
      searchable =
        [project["title"], project["desc"], project["type"], project["client"]] ++
          (project["techs"] || []) ++ (project["tags"] || [])

      Enum.any?(searchable, fn value ->
        is_binary(value) and String.contains?(String.downcase(value), query)
      end)
    end)
  end

  defp filter_by_techs(projects, []), do: projects

  defp filter_by_techs(projects, techs) do
    Enum.filter(projects, fn project ->
      Enum.all?(techs, &(&1 in (project["techs"] || [])))
    end)
  end

  # Ces valeurs viennent du navigateur : liste blanche, jamais String.to_atom/1
  # (chaque atome créé est permanent et la table des atomes est bornée).
  defp view_mode("list"), do: :list
  defp view_mode(_), do: :grid

  defp sort_key("popular"), do: :popular
  defp sort_key("likes"), do: :likes
  defp sort_key(_), do: :recent

  defp sort_projects(projects, :recent) do
    Enum.sort_by(projects, &(&1["year"] || 0), :desc)
  end

  defp sort_projects(projects, :popular) do
    Enum.sort_by(projects, &stat(&1, "views"), :desc)
  end

  defp sort_projects(projects, :likes) do
    Enum.sort_by(projects, &stat(&1, "likes"), :desc)
  end
end
