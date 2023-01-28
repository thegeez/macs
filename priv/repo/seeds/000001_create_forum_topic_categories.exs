# mix run priv/repo/seeds/*<filename>.exs
# ./bin/macs rpc "Code.eval_file \"lib/macs-0.1.0/priv/cmd/<file_name>.exs\""
for attrs <- [%{title: "Improv Discussion",
                description: "Improv Discussion",
                position: 150
              },
              %{title: "Stand-Up Discussion",
                description: "Stand-Up Discussion",
                position: 350
              },
              %{title: "General Discussion",
                description: "General Discussion",
                position: 550
              },
              %{title: "SpotlightBoard Help and Discussion",
                description: "SpotlightBoard Help Discussion",
                position: 850
              }
             ] do
    {:ok, _} = try do
                 Macs.Forum.create_topic_category(attrs)
               rescue
                 e -> {:ok, nil} # assume idempotent
               end
end

# Macs.Forum.TopicCategory.changeset(%Macs.Forum.TopicCategory{},(%{title: "Improv Shows"}))

