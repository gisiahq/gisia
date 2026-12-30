namespace :api do
  namespace :v4 do
    draw 'api/v4/internal'
    draw 'api/v4/runners'
    draw 'api/v4/jobs'
    draw 'api/v4/geo'
    draw 'api/v4/issues'
    draw 'api/v4/projects'
    draw 'api/v4/users'
    draw 'api/v4/groups'
    draw 'api/v4/personal_access_tokens'
    draw 'api/v4/cli'
  end
end
